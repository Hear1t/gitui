import SwiftUI

@main
struct GitUIApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .preferredColorScheme(.dark)
                .tint(.cyberGreen)
                .frame(minWidth: 700, idealWidth: 1280,
                       minHeight: 600, idealHeight: 820)
                .task { appState.startAIRefreshTimer() }
        }
        .windowStyle(.hiddenTitleBar)
        .windowToolbarStyle(.unifiedCompact(showsTitle: false))
        .windowResizability(.contentMinSize)
        .defaultSize(width: 1280, height: 820)
        .commands {
            CommandGroup(after: .toolbar) {
                Button("折叠/展开侧边栏") {
                    appState.toggleSidebar()
                }
                .keyboardShortcut("\\", modifiers: .command)

                Button("刷新仓库") {
                    Task { await appState.refresh() }
                }
                .keyboardShortcut("r", modifiers: .command)
                .disabled(!appState.isLoaded)
            }
        }
    }
}
