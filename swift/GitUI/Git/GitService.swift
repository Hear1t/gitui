import Foundation

/// 通过 Process 直接调用系统 git CLI 的服务层。所有 IO 都在 actor 内串行化，
/// 保证 SwiftUI 视图永远不会在主线程被 fork/wait 阻塞。
actor GitService {
    static let shared = GitService()

    private let gitExecutable: String

    init(gitExecutable: String? = nil) {
        if let path = gitExecutable {
            self.gitExecutable = path
        } else {
            self.gitExecutable = Self.discoverGit()
        }
    }

    // MARK: - 1. is_git_repo

    func isGitRepo(_ path: String) async -> Bool {
        do {
            _ = try await runGit(["rev-parse", "--git-dir"], cwd: path)
            return true
        } catch {
            return false
        }
    }

    // MARK: - 2. get_repo_info

    func repoInfo(_ path: String) async throws -> RepoInfo {
        let branch = try await runGit(["rev-parse", "--abbrev-ref", "HEAD"], cwd: path)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let statusOut = try await runGit(["status", "--porcelain"], cwd: path)

        var staged = 0
        var unstaged = 0
        var untracked = 0

        for line in statusOut.split(separator: "\n", omittingEmptySubsequences: true) where line.count >= 2 {
            let chars = Array(line)
            let x = chars[0]
            let y = chars[1]
            if x != " " && x != "?" { staged += 1 }
            if y != " " && y != "?" { unstaged += 1 }
            if x == "?" && y == "?" { untracked += 1 }
        }

        return RepoInfo(
            branch: branch,
            isClean: statusOut.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            stagedCount: staged,
            unstagedCount: unstaged,
            untrackedCount: untracked
        )
    }

    // MARK: - 3. get_status

    func status(_ path: String) async throws -> [FileChange] {
        let out = try await runGit(["status", "--porcelain"], cwd: path)
        var files: [FileChange] = []

        for line in out.split(separator: "\n", omittingEmptySubsequences: true) where line.count >= 3 {
            let chars = Array(line)
            let x = chars[0]
            let y = chars[1]
            let filePath = String(line.dropFirst(3))
            let status = FileChangeStatus(porcelainX: x, y: y)
            files.append(FileChange(
                path: filePath,
                status: status,
                staged: x != " " && x != "?"
            ))
        }

        return files
    }

    // MARK: - 4. get_log

    func log(_ path: String, limit: Int = 200) async throws -> [GitCommit] {
        let format = "%H|%h|%an|%ae|%aI|%s|%P"
        let out = try await runGit(
            ["log", "--format=\(format)", "-n\(limit)"],
            cwd: path
        )

        var commits: [GitCommit] = []
        for raw in out.split(separator: "\n", omittingEmptySubsequences: true) {
            let parts = raw.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            guard parts.count >= 6 else { continue }

            let parents: [String]
            if parts.count >= 7 && !parts[6].isEmpty {
                parents = parts[6].split(separator: " ").map(String.init)
            } else {
                parents = []
            }

            commits.append(GitCommit(
                hash: parts[0],
                shortHash: parts[1],
                author: parts[2],
                email: parts[3],
                date: parts[4],
                message: parts[5],
                parents: parents
            ))
        }
        return commits
    }

    // MARK: - 5. get_branches

    func branches(_ path: String) async throws -> [GitBranch] {
        let out = try await runGit(["branch", "-a"], cwd: path)
        var list: [GitBranch] = []

        for raw in out.split(separator: "\n", omittingEmptySubsequences: true) where raw.count >= 2 {
            let isCurrent = raw.first == "*"
            let trimmed = String(raw.dropFirst(2)).trimmingCharacters(in: .whitespaces)
            if trimmed.contains("->") { continue }  // skip "remotes/origin/HEAD -> origin/main"
            list.append(GitBranch(name: trimmed, isCurrent: isCurrent))
        }
        return list
    }

    // MARK: - 6. get_diff (全局或某 target)

    func diff(_ path: String, target: String = "", staged: Bool = false) async throws -> String {
        var args = ["diff"]
        if staged { args.append("--cached") }
        if !target.isEmpty && target != "HEAD" { args.append(target) }
        return try await runGit(args, cwd: path)
    }

    // MARK: - 7. get_file_diff

    func fileDiff(_ path: String, filePath: String, staged: Bool = false) async throws -> String {
        var args = ["diff"]
        if staged { args.append("--cached") }
        args.append("--")
        args.append(filePath)
        return try await runGit(args, cwd: path)
    }

    /// 单 commit 的 diff（用在 HistoryView 选中某 commit 后展示）
    func commitDiff(_ path: String, hash: String) async throws -> String {
        try await runGit(["show", "--patch", "--format=", hash], cwd: path)
    }

    // MARK: - 8. get_commit_files

    func commitFiles(_ path: String, hash: String) async throws -> [CommitFile] {
        let out = try await runGit(["show", "--name-status", "--format=", hash], cwd: path)
        var files: [CommitFile] = []
        for raw in out.split(separator: "\n", omittingEmptySubsequences: true) {
            let parts = raw.split(separator: "\t", omittingEmptySubsequences: true).map(String.init)
            guard parts.count >= 2 else { continue }
            files.append(CommitFile(
                path: parts[1],
                status: CommitFileStatus(letter: parts[0])
            ))
        }
        return files
    }

    // MARK: - 9. scan_repos

    static let scanSkipDirs: Set<String> = [
        "node_modules", "target", ".cargo", ".rustup", ".npm", "dist", "build",
        ".git", ".cache", ".local", "Library", "Applications", "Downloads",
        "Pictures", "Movies", "Music", "Public", ".Trash", ".vscode", ".idea",
        ".agentflow", ".agents", ".claude", ".codex", ".kimi", ".config",
        "DerivedData"
    ]

    func scanRepos(root: String, maxDepth: Int = 4) async throws -> [ScannedRepo] {
        var repos: [ScannedRepo] = []
        try Self.scanDir(URL(fileURLWithPath: root),
                         depth: 0,
                         maxDepth: maxDepth,
                         repos: &repos)
        repos.sort { $0.name.lowercased() < $1.name.lowercased() }
        return repos
    }

    private static func scanDir(_ url: URL,
                                depth: Int,
                                maxDepth: Int,
                                repos: inout [ScannedRepo]) throws {
        guard depth <= maxDepth else { return }
        let fm = FileManager.default
        let entries: [URL]
        do {
            entries = try fm.contentsOfDirectory(at: url,
                                                  includingPropertiesForKeys: [.isDirectoryKey],
                                                  options: [.skipsHiddenFiles, .skipsPackageDescendants])
        } catch {
            return
        }

        for entry in entries {
            let name = entry.lastPathComponent
            if name.hasPrefix(".") { continue }
            if scanSkipDirs.contains(name) { continue }

            let isDir = (try? entry.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            guard isDir else { continue }

            let gitDir = entry.appendingPathComponent(".git")
            var isGitDirDir: ObjCBool = false
            if fm.fileExists(atPath: gitDir.path, isDirectory: &isGitDirDir), isGitDirDir.boolValue {
                repos.append(ScannedRepo(path: entry.path, name: name))
            }

            try scanDir(entry, depth: depth + 1, maxDepth: maxDepth, repos: &repos)
        }
    }

    // MARK: - 10. get_languages

    func languages(_ path: String) async throws -> [LanguageStat] {
        let skipDirs: Set<String> = ["node_modules", "target", ".git", ".cargo", ".rustup",
                                     "dist", "build", ".cache", ".next", ".nuxt", ".output",
                                     "coverage", "vendor", "DerivedData", "Pods"]
        let skipExts: Set<String> = ["bin","exe","dll","so","dylib","o","a","lib","pdb","dSYM",
                                     "zip","tar","gz","rar","7z","jpg","jpeg","png","gif","svg",
                                     "ico","webp","mp3","mp4","avi","mov","wmv","pdf","doc",
                                     "docx","xls","xlsx","ppt","pptx","ttf","otf","woff","woff2","eot"]

        var bytesByExt: [String: UInt64] = [:]
        Self.collectFiles(URL(fileURLWithPath: path),
                          skipDirs: skipDirs,
                          skipExts: skipExts,
                          bytesByExt: &bytesByExt)

        var aggregated: [String: (UInt64, String)] = [:]
        for (ext, bytes) in bytesByExt {
            let (lang, color) = Self.languageInfo(forExt: ext)
            if var current = aggregated[lang] {
                current.0 += bytes
                aggregated[lang] = current
            } else {
                aggregated[lang] = (bytes, color)
            }
        }

        let total = aggregated.values.map { $0.0 }.reduce(0, +)
        guard total > 0 else { return [] }

        let stats = aggregated.map { (name, payload) -> LanguageStat in
            let pct = (Double(payload.0) / Double(total)) * 100
            return LanguageStat(name: name,
                                bytes: payload.0,
                                percentage: (pct * 100).rounded() / 100,
                                colorHex: payload.1)
        }
        .filter { $0.percentage >= 0.01 }
        .sorted { $0.bytes > $1.bytes }

        return stats
    }

    private static func collectFiles(_ dir: URL,
                                     skipDirs: Set<String>,
                                     skipExts: Set<String>,
                                     bytesByExt: inout [String: UInt64]) {
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(at: dir,
                                                        includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey],
                                                        options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { return }
        for entry in entries {
            let name = entry.lastPathComponent
            if name.hasPrefix(".") { continue }
            if skipDirs.contains(name) { continue }
            let isDir = (try? entry.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            if isDir {
                collectFiles(entry, skipDirs: skipDirs, skipExts: skipExts, bytesByExt: &bytesByExt)
            } else {
                let ext = entry.pathExtension.lowercased()
                if !ext.isEmpty {
                    if skipExts.contains(ext) { continue }
                    let size = (try? entry.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
                    bytesByExt[ext, default: 0] += UInt64(size)
                } else {
                    let baseName = entry.lastPathComponent
                    if baseName == "Dockerfile" || baseName.hasPrefix("Dockerfile.") {
                        let size = (try? entry.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
                        bytesByExt["dockerfile", default: 0] += UInt64(size)
                    } else if baseName.hasPrefix("Makefile") || baseName == "makefile" {
                        let size = (try? entry.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
                        bytesByExt["makefile", default: 0] += UInt64(size)
                    } else if baseName == "LICENSE" || baseName == "README" || baseName.hasPrefix("README.") {
                        continue
                    } else {
                        let size = (try? entry.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
                        bytesByExt["other", default: 0] += UInt64(size)
                    }
                }
            }
        }
    }

    private static func languageInfo(forExt ext: String) -> (String, String) {
        switch ext.lowercased() {
        case "rs":                                 return ("Rust",       "#f43f5e")
        case "js","jsx","mjs","cjs":               return ("JavaScript", "#fb923c")
        case "ts","tsx":                           return ("TypeScript", "#facc15")
        case "py","pyw","pyi":                     return ("Python",     "#4ade80")
        case "go":                                 return ("Go",         "#22d3ee")
        case "java":                               return ("Java",       "#3b82f6")
        case "c":                                  return ("C",          "#a855f7")
        case "cpp","cc","cxx","hpp","hxx":         return ("C++",        "#ec4899")
        case "h":                                  return ("C Header",   "#f472b6")
        case "swift":                              return ("Swift",      "#fb7185")
        case "kt","kts":                           return ("Kotlin",     "#c084fc")
        case "rb":                                 return ("Ruby",       "#f87171")
        case "php":                                return ("PHP",        "#818cf8")
        case "html","htm":                         return ("HTML",       "#fb923c")
        case "css","scss","sass","less","styl":    return ("CSS",        "#38bdf8")
        case "json":                               return ("JSON",       "#a3e635")
        case "md","markdown","mdx":                return ("Markdown",   "#f472b6")
        case "yaml","yml":                         return ("YAML",       "#fde047")
        case "sh","bash","zsh","fish","ksh":       return ("Shell",      "#5eead4")
        case "vue":                                return ("Vue",        "#34d399")
        case "sql":                                return ("SQL",        "#60a5fa")
        case "dockerfile":                         return ("Dockerfile", "#818cf8")
        case "toml":                               return ("TOML",       "#f87171")
        case "xml":                                return ("XML",        "#fbbf24")
        case "csv","tsv":                          return ("CSV",        "#c084fc")
        case "lock":                               return ("Lockfile",   "#64748b")
        default:                                   return ("Other",      "#475569")
        }
    }

    // MARK: - 11. checkout_branch

    @discardableResult
    func checkoutBranch(_ path: String, branch: String) async throws -> String {
        try await runGit(["checkout", branch], cwd: path)
    }

    // MARK: - 额外：ahead/behind 远程

    /// Returns (ahead, behind) — 当前分支相对其 upstream
    func aheadBehind(_ path: String) async -> (ahead: Int, behind: Int)? {
        do {
            let out = try await runGit(
                ["rev-list", "--left-right", "--count", "HEAD...@{u}"],
                cwd: path
            )
            let parts = out.split(separator: "\t").map { Int($0.trimmingCharacters(in: .whitespaces)) ?? 0 }
            guard parts.count == 2 else { return nil }
            return (parts[0], parts[1])
        } catch {
            return nil
        }
    }

    // MARK: - Process 包装

    @discardableResult
    private func runGit(_ args: [String], cwd: String) async throws -> String {
        try await Task.detached(priority: .userInitiated) { [gitExecutable] in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: gitExecutable)
            process.arguments = args
            process.currentDirectoryURL = URL(fileURLWithPath: cwd)

            let stdoutPipe = Pipe()
            let stderrPipe = Pipe()
            process.standardOutput = stdoutPipe
            process.standardError = stderrPipe

            do {
                try process.run()
            } catch {
                throw GitServiceError.gitNotFound
            }

            let outData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
            let errData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()

            let stdout = String(data: outData, encoding: .utf8) ?? ""
            let stderr = String(data: errData, encoding: .utf8) ?? ""

            if process.terminationStatus != 0 {
                let cmd = "git " + args.joined(separator: " ")
                throw GitServiceError.commandFailed(cmd,
                                                    exitCode: process.terminationStatus,
                                                    stderr: stderr.isEmpty ? stdout : stderr)
            }

            return stdout
        }.value
    }

    private static func discoverGit() -> String {
        let candidates = [
            "/usr/bin/git",
            "/opt/homebrew/bin/git",
            "/usr/local/bin/git"
        ]
        for path in candidates where FileManager.default.isExecutableFile(atPath: path) {
            return path
        }
        return "/usr/bin/git"
    }
}
