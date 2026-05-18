import SwiftUI

struct RootView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        ZStack(alignment: .topLeading) {
            HStack(spacing: 0) {
                SidebarView()
                    .frame(width: app.sidebarWidth)
                    .background(SidebarBackground())
                    .overlay(alignment: .trailing) {
                        Rectangle()
                            .fill(.borderDim)
                            .frame(width: 1)
                    }

                VStack(spacing: 0) {
                    Color.clear.frame(height: 28)
                    RepoPathBar()
                    ZStack {
                        Color.bgVoid
                        placeholderForPage(app.currentPage)
                        ScanlineOverlay()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.bgVoid)
            }
            .ignoresSafeArea()

            HStack(spacing: 0) {
                Color.clear.frame(width: 78, height: 28)
                Button {
                    app.toggleSidebar()
                } label: {
                    Image(systemName: app.sidebarCollapsed ? "sidebar.left" : "sidebar.leading")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.textSecondary)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("折叠/展开侧边栏 ⌘\\")
            }
        }
        .animation(.smooth(duration: 0.28), value: app.sidebarCollapsed)
        .background(
            WindowAccessor { window in
                app.nsWindow = window
                window.configureCyberpunkChrome()
            }
        )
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

/// Sidebar 背景层：Liquid Glass + 暗色叠加 + 微妙的网格 hint
private struct SidebarBackground: View {
    var body: some View {
        Rectangle()
            .fill(.thickMaterial)
            .overlay(.bgPanel.opacity(0.55))
            .overlay(
                Canvas { ctx, size in
                    let spacing: CGFloat = 24
                    for x in stride(from: 0, to: size.width, by: spacing) {
                        ctx.fill(Path(CGRect(x: x, y: 0, width: 0.5, height: size.height)),
                                 with: .color(.cyberGreen.opacity(0.025)))
                    }
                    for y in stride(from: 0, to: size.height, by: spacing) {
                        ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 0.5)),
                                 with: .color(.cyberGreen.opacity(0.025)))
                    }
                }
            )
    }
}

struct RepoPathBar: View {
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
                    .fill(.bgVoid)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5)
                            .stroke(.borderDim, lineWidth: 1)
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
            Divider().overlay(.borderDim)
        }
    }
}
