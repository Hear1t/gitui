import Foundation
import Observation
import AppKit

enum Page: String, CaseIterable, Identifiable {
    case dashboard
    case history
    case changes
    case aiMonitor

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dashboard: "仪表盘"
        case .history:   "提交历史"
        case .changes:   "未提交更改"
        case .aiMonitor: "AI Monitor"
        }
    }

    var symbolName: String {
        switch self {
        case .dashboard: "square.grid.2x2"
        case .history:   "clock.arrow.circlepath"
        case .changes:   "doc.on.doc"
        case .aiMonitor: "cpu"
        }
    }
}

private let sidebarCollapsedKey = "com.gitui.sidebar.collapsed"
private let lastRepoPathKey     = "com.gitui.last.repo.path"

enum LoadState: Equatable {
    case idle
    case loading
    case loaded
    case failed(String)
}

@Observable
@MainActor
final class AppState {
    static let sidebarExpandedWidth: CGFloat = 220
    static let sidebarCollapsedWidth: CGFloat = 64

    var repoPath: String = UserDefaults.standard.string(forKey: lastRepoPathKey) ?? ""
    var currentPage: Page = .dashboard

    private var sidebarCollapsedStorage: Bool = UserDefaults.standard.bool(forKey: sidebarCollapsedKey)
    var sidebarCollapsed: Bool { sidebarCollapsedStorage }
    var sidebarWidth: CGFloat { sidebarCollapsed ? Self.sidebarCollapsedWidth : Self.sidebarExpandedWidth }

    var nsWindow: NSWindow?

    // MARK: - 全盘扫描

    var scannedRepos: [ScannedRepo] = []
    var isScanning: Bool = false
    var showRepoList: Bool = false

    // MARK: - AI Token 监控

    var aiStats: [AIToolStats] = []
    var isLoadingAI: Bool = false
    private var aiRefreshTimer: Timer?

    // MARK: - Repo 状态

    var loadState: LoadState = .idle
    var repoInfo: RepoInfo?
    var statusFiles: [FileChange] = []
    var commits: [GitCommit] = []
    var branches: [GitBranch] = []
    var languages: [LanguageStat] = []
    var aheadBehind: (ahead: Int, behind: Int)?
    var selectedCommit: GitCommit?
    var selectedCommitFiles: [CommitFile] = []
    var selectedCommitDiff: String = ""
    var selectedChangeFile: FileChange?
    var selectedChangeDiff: String = ""

    /// 当前选中的分支名（切换分支后刷新历史）
    var selectedBranch: String? = nil

    var isLoaded: Bool {
        if case .loaded = loadState { return true }
        return false
    }

    var isLoading: Bool {
        if case .loading = loadState { return true }
        return false
    }

    // MARK: - Sidebar 折叠

    func toggleSidebar() {
        let newCollapsed = !sidebarCollapsedStorage
        let widthDelta = (newCollapsed ? -1 : 1) * (Self.sidebarExpandedWidth - Self.sidebarCollapsedWidth)
        sidebarCollapsedStorage = newCollapsed
        UserDefaults.standard.set(newCollapsed, forKey: sidebarCollapsedKey)
        nsWindow?.animateWidthChange(by: widthDelta)
    }

    // MARK: - 全盘扫描本地 git 项目

    func scanLocalRepos() async {
        isScanning = true
        showRepoList = true
        let home = NSHomeDirectory()
        do {
            scannedRepos = try await GitService.shared.scanRepos(root: home, maxDepth: 4)
        } catch {
            scannedRepos = []
        }
        isScanning = false
    }

    func selectScannedRepo(_ repo: ScannedRepo) {
        repoPath = repo.path
        showRepoList = false
        Task { await loadRepo() }
    }

    // MARK: - 加载仓库

    func loadRepo() async {
        let path = repoPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !path.isEmpty else {
            loadState = .failed("请先输入仓库路径")
            return
        }

        loadState = .loading

        let service = GitService.shared
        let isRepo = await service.isGitRepo(path)
        guard isRepo else {
            loadState = .failed("路径不是 git 仓库：\(path)")
            return
        }

        UserDefaults.standard.set(path, forKey: lastRepoPathKey)

        do {
            async let info = service.repoInfo(path)
            async let files = service.status(path)
            async let log = service.log(path, limit: 200)
            async let brs = service.branches(path)
            async let langs = service.languages(path)
            let ab = (await service.aheadBehind(path)) ?? (0, 0)

            self.repoInfo = try await info
            self.statusFiles = try await files
            self.commits = try await log
            self.branches = try await brs
            self.languages = try await langs
            self.aheadBehind = (ahead: ab.ahead, behind: ab.behind)
            self.selectedBranch = self.repoInfo?.branch

            self.selectedCommit = self.commits.first
            if let first = self.selectedCommit {
                await loadCommitDetail(first)
            }
            self.selectedChangeFile = self.statusFiles.first
            if let first = self.selectedChangeFile {
                await loadChangeDiff(first)
            }

            self.loadState = .loaded
        } catch {
            self.loadState = .failed(error.localizedDescription)
        }
    }

    // MARK: - 切换分支

    func switchBranch(_ branch: GitBranch) async {
        guard branch.name != selectedBranch else { return }
        let service = GitService.shared
        do {
            try await service.checkoutBranch(repoPath, branch: branch.name)
            selectedBranch = branch.name
            await loadRepo()
        } catch {
            loadState = .failed("切换分支失败：\(error.localizedDescription)")
        }
    }

    // MARK: - Commit 详情

    func loadCommitDetail(_ commit: GitCommit) async {
        let service = GitService.shared
        do {
            async let files = service.commitFiles(repoPath, hash: commit.hash)
            async let diff  = service.commitDiff(repoPath, hash: commit.hash)
            self.selectedCommitFiles = try await files
            self.selectedCommitDiff  = try await diff
        } catch {
            self.selectedCommitFiles = []
            self.selectedCommitDiff = "// 加载 diff 失败：\(error.localizedDescription)"
        }
    }

    func selectCommit(_ commit: GitCommit) {
        self.selectedCommit = commit
        Task { await loadCommitDetail(commit) }
    }

    func loadChangeDiff(_ change: FileChange) async {
        let service = GitService.shared
        do {
            self.selectedChangeDiff = try await service.fileDiff(repoPath,
                                                                  filePath: change.path,
                                                                  staged: change.staged)
        } catch {
            self.selectedChangeDiff = "// 加载 diff 失败：\(error.localizedDescription)"
        }
    }

    func selectChangeFile(_ change: FileChange) {
        self.selectedChangeFile = change
        Task { await loadChangeDiff(change) }
    }

    func refresh() async {
        await loadRepo()
    }

    // MARK: - AI Token 统计

    func loadAIStats() async {
        isLoadingAI = true
        aiStats = await AITokenService.shared.scanAll()
        isLoadingAI = false
    }

    func startAIRefreshTimer() {
        aiRefreshTimer?.invalidate()
        aiRefreshTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.loadAIStats()
            }
        }
        Task { await loadAIStats() }
    }

    func stopAIRefreshTimer() {
        aiRefreshTimer?.invalidate()
        aiRefreshTimer = nil
    }
}
