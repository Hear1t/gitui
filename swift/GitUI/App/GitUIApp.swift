import SwiftUI

@main
struct GitUIApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .frame(minWidth: 1000, minHeight: 700)
                .preferredColorScheme(.dark)
                .tint(.cyberGreen)
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified(showsTitle: false))
        .defaultSize(width: 1280, height: 820)
        .commands {
            CommandGroup(after: .toolbar) {
                Button("折叠/展开侧边栏") {
                    appState.sidebarCollapsed.toggle()
                }
                .keyboardShortcut("\\", modifiers: .command)
            }
        }
    }
}
