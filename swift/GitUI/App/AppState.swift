import Foundation
import Observation
import AppKit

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
    /// 侧边栏宽度：展开 / 收起
    static let sidebarExpandedWidth: CGFloat = 220
    static let sidebarCollapsedWidth: CGFloat = 64

    var repoPath: String = ""
    var currentPage: Page = .dashboard

    private var sidebarCollapsedStorage: Bool = UserDefaults.standard.bool(forKey: sidebarCollapsedKey)

    /// 侧边栏当前状态（只读访问；写入请用 toggleSidebar）
    var sidebarCollapsed: Bool {
        sidebarCollapsedStorage
    }

    var sidebarWidth: CGFloat {
        sidebarCollapsed ? Self.sidebarCollapsedWidth : Self.sidebarExpandedWidth
    }

    /// 主窗口引用（在 RootView 中通过 WindowAccessor 注入）
    var nsWindow: NSWindow?

    /// 折叠/展开侧边栏：同步触发 SwiftUI 内部动画 + NSWindow 宽度动画
    func toggleSidebar() {
        let newCollapsed = !sidebarCollapsedStorage
        let widthDelta = (newCollapsed ? -1 : 1) * (Self.sidebarExpandedWidth - Self.sidebarCollapsedWidth)

        sidebarCollapsedStorage = newCollapsed
        UserDefaults.standard.set(newCollapsed, forKey: sidebarCollapsedKey)

        nsWindow?.animateWidthChange(by: widthDelta)
    }
}
