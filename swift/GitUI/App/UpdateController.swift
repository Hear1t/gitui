import Foundation

/// Sparkle 2 自动更新控制器的占位实现。
///
/// 当接入 Sparkle SPM 包后，只需：
/// 1. project.yml 取消注释 packages/Sparkle 配置
/// 2. 把此文件中的 import Sparkle 取消注释
/// 3. 取消 SPUStandardUpdaterController 的注释
/// 4. 在 Info.plist 中配置 SUFeedURL
///
/// 目前的 stub 实现在菜单栏 UI 上不会有可见效果。
@MainActor
final class UpdateController {
    static let shared = UpdateController()

    // 接入 Sparkle 后取消以下注释：
    // import Sparkle
    // private let updaterController: SPUStandardUpdaterController

    private init() {
        // updaterController = SPUStandardUpdaterController(
        //     startingUpdater: true,
        //     updaterDelegate: nil,
        //     userDriverDelegate: nil
        // )
    }

    func checkForUpdates() {
        // updaterController.checkForUpdates(nil)
        print("[UpdateController] Sparkle 尚未接入，跳过更新检查")
    }

    var canCheckForUpdates: Bool {
        // updaterController.updater.canCheckForUpdates
        false
    }
}
