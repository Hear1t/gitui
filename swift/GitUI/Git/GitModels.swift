import Foundation

// MARK: - File status (working tree)

enum FileChangeStatus: String, Codable, Hashable {
    case untracked          = "Untracked"
    case added              = "Added"
    case addedModified      = "Added (modified)"
    case modifiedStaged     = "Modified (staged)"
    case modifiedBoth       = "Modified (staged+unstaged)"
    case renamed            = "Renamed"
    case deletedStaged      = "Deleted (staged)"
    case modified           = "Modified"
    case deleted            = "Deleted"
    case changed            = "Changed"

    init(porcelainX x: Character, y: Character) {
        switch (x, y) {
        case ("?", "?"): self = .untracked
        case ("A", " "): self = .added
        case ("A", "M"): self = .addedModified
        case ("M", " "): self = .modifiedStaged
        case ("M", "M"): self = .modifiedBoth
        case ("R", _):   self = .renamed
        case ("D", " "): self = .deletedStaged
        case (" ", "M"): self = .modified
        case (" ", "D"): self = .deleted
        default:         self = .changed
        }
    }

    /// 三色映射，UI 层直接用
    var tint: GitTint {
        switch self {
        case .untracked: return .cyan
        case .added, .addedModified: return .green
        case .modified, .modifiedStaged, .modifiedBoth, .renamed, .changed: return .yellow
        case .deleted, .deletedStaged: return .red
        }
    }
}

enum GitTint {
    case green, cyan, yellow, red, dim
}

struct FileChange: Identifiable, Hashable {
    var id: String { path }
    let path: String
    let status: FileChangeStatus
    let staged: Bool
}

// MARK: - Repo info

struct RepoInfo: Equatable {
    let branch: String
    let isClean: Bool
    let stagedCount: Int
    let unstagedCount: Int
    let untrackedCount: Int

    /// 总变更数 (展示在 dashboard 大数字)
    var totalChanges: Int { stagedCount + unstagedCount + untrackedCount }
}

// MARK: - Commit (log entry)

struct GitCommit: Identifiable, Hashable {
    var id: String { hash }
    let hash: String
    let shortHash: String
    let author: String
    let email: String
    let date: String     // 原始 ISO-ish 日期字符串
    let message: String
    let parents: [String]

    /// 取消息第一行（不少 git 模型把首行当 subject）
    var subject: String {
        message.split(separator: "\n", maxSplits: 1).first.map(String.init) ?? message
    }

    /// 显示用的相对时间字符串
    var relativeDate: String {
        guard let formatted = Self.relativeFormatter.string(for: parsedDate) else { return date }
        return formatted
    }

    private var parsedDate: Date? {
        Self.isoFormatter.date(from: date)
    }

    nonisolated(unsafe) private static let isoFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds, .withSpaceBetweenDateAndTime]
        return f
    }()

    nonisolated(unsafe) private static let relativeFormatter: RelativeDateTimeFormatter = {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .abbreviated
        f.locale = Locale(identifier: "zh_Hans_CN")
        return f
    }()
}

// MARK: - Branch

struct GitBranch: Identifiable, Hashable {
    var id: String { name }
    let name: String
    let isCurrent: Bool
    let isRemote: Bool

    init(name: String, isCurrent: Bool) {
        self.isCurrent = isCurrent
        self.isRemote = name.hasPrefix("remotes/")
        if isRemote {
            self.name = String(name.dropFirst("remotes/".count))
        } else {
            self.name = name
        }
    }
}

// MARK: - Commit-level file (git show)

enum CommitFileStatus: String, Hashable {
    case added    = "Added"
    case modified = "Modified"
    case deleted  = "Deleted"
    case renamed  = "Renamed"
    case changed  = "Changed"

    init(letter: String) {
        switch letter.prefix(1) {
        case "A": self = .added
        case "M": self = .modified
        case "D": self = .deleted
        case "R": self = .renamed
        default:  self = .changed
        }
    }

    var tint: GitTint {
        switch self {
        case .added:    return .green
        case .modified: return .yellow
        case .deleted:  return .red
        case .renamed:  return .cyan
        case .changed:  return .dim
        }
    }
}

struct CommitFile: Identifiable, Hashable {
    var id: String { path }
    let path: String
    let status: CommitFileStatus
}

// MARK: - Scanned repo (from scan_repos)

struct ScannedRepo: Identifiable, Hashable {
    var id: String { path }
    let path: String
    let name: String
}

// MARK: - Language stats

struct LanguageStat: Identifiable, Hashable {
    var id: String { name }
    let name: String
    let bytes: UInt64
    let percentage: Double
    let colorHex: String
}

// MARK: - Errors

enum GitServiceError: LocalizedError {
    case gitNotFound
    case notARepo(String)
    case commandFailed(String, exitCode: Int32, stderr: String)
    case invalidOutput(String)

    var errorDescription: String? {
        switch self {
        case .gitNotFound:
            return "找不到 git 可执行文件。请确认已安装 Xcode Command Line Tools（在终端跑 xcode-select --install）。"
        case .notARepo(let path):
            return "路径不是一个 git 仓库：\(path)"
        case .commandFailed(let cmd, let code, let err):
            return "git 命令失败 (exit \(code))：\(cmd)\n\(err)"
        case .invalidOutput(let desc):
            return "无法解析 git 输出：\(desc)"
        }
    }
}
