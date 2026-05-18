import Foundation
import Observation

enum Page: String, CaseIterable, Identifiable {
    case dashboard
    case history
    case changes

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dashboard: "仪表盘"
        case .history:   "提交历史"
        case .changes:   "未提交更改"
        }
    }

    var symbolName: String {
        switch self {
        case .dashboard: "square.grid.2x2"
        case .history:   "clock.arrow.circlepath"
        case .changes:   "doc.on.doc"
        }
    }
}

private let sidebarCollapsedKey = "com.gitui.sidebar.collapsed"

@Observable
@MainActor
final class AppState {
    var repoPath: String = ""
    var currentPage: Page = .dashboard

    private var sidebarCollapsedStorage: Bool = UserDefaults.standard.bool(forKey: sidebarCollapsedKey)

    var sidebarCollapsed: Bool {
        get { sidebarCollapsedStorage }
        set {
            sidebarCollapsedStorage = newValue
            UserDefaults.standard.set(newValue, forKey: sidebarCollapsedKey)
        }
    }
}
