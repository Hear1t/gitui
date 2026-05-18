import SwiftUI

struct RootView: View {
    @Environment(AppState.self) private var app
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            SidebarView()
                .navigationSplitViewColumnWidth(
                    min: 60, ideal: app.sidebarCollapsed ? 60 : 220, max: 240
                )
                .toolbar(removing: .sidebarToggle)
        } detail: {
            VStack(spacing: 0) {
                RepoPathBar()

                ZStack {
                    Color.bgVoid.ignoresSafeArea()
                    placeholderForPage(app.currentPage)
                    ScanlineOverlay()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .animation(.smooth(duration: 0.32), value: app.sidebarCollapsed)
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button {
                    app.sidebarCollapsed.toggle()
                } label: {
                    Image(systemName: "sidebar.left")
                }
                .help("折叠/展开侧边栏 ⌘\\")
            }
        }
    }

    @ViewBuilder
    private func placeholderForPage(_ page: Page) -> some View {
        VStack(spacing: 14) {
            Image(systemName: page.symbolName)
                .font(.system(size: 56, weight: .light))
                .foregroundStyle(.cyberGreen.opacity(0.4))
                .shadow(color: .cyberGreen.opacity(0.4), radius: 18)

            Text(page.title)
                .font(.display(size: 24, weight: .bold))
                .tracking(3.0)
                .foregroundStyle(.textPrimary)

            Text("PHASE 0 · 主壳已就绪，等待数据层接入")
                .font(.tech(size: 10, weight: .semibold))
                .tracking(2.0)
                .foregroundStyle(.textDim)
        }
    }
}

private struct RepoPathBar: View {
    @Environment(AppState.self) private var app

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "folder.badge.gearshape")
                    .font(.system(size: 12, weight: .medium))
                Text("仓库路径")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.6)
            }
            .foregroundStyle(.textDim)

            TextField("输入本地 Git 仓库绝对路径...", text: Binding(
                get: { app.repoPath },
                set: { app.repoPath = $0 }
            ))
            .textFieldStyle(.plain)
            .font(.tech(size: 12))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 5)
                    .fill(Color.bgVoid)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5)
                            .stroke(Color.borderDim, lineWidth: 1)
                    )
            )

            Button {} label: {
                Label("扫描", systemImage: "scope")
                    .labelStyle(.titleAndIcon)
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.5)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .tint(.cyberCyan)
            .disabled(true)
            .help("Phase 0 待接入")

            Button {} label: {
                Label("检查更新", systemImage: "arrow.down.circle")
                    .labelStyle(.titleAndIcon)
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.5)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .tint(.cyberGreen)
            .disabled(true)
            .help("Phase 6 接入 Sparkle")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.thinMaterial)
        .overlay(alignment: .bottom) {
            Divider()
                .overlay(Color.borderDim)
        }
    }
}
