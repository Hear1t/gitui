import SwiftUI

struct RootView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        HStack(spacing: 0) {
            SidebarView()
                .frame(width: app.sidebarWidth)
                .background(SidebarBackground())
                .overlay(alignment: .trailing) { hairline }

            VStack(spacing: 0) {
                RepoPathBar()

                ZStack {
                    MainCanvasBackground()
                    pageContent
                    ScanlineOverlay()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.bgVoid)
        }
        .toolbar { toolbarContent }
        .toolbarBackground(.hidden, for: .windowToolbar)
        .animation(.smooth(duration: 0.28), value: app.sidebarCollapsed)
        .background(
            WindowAccessor { window in
                app.nsWindow = window
                window.configureCyberpunkChrome()
            }
        )
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .navigation) {
            SidebarToggleButton()
        }
        ToolbarItem(placement: .principal) {
            BreadcrumbView(page: app.currentPage)
        }
    }

    private var hairline: some View {
        Rectangle()
            .fill(.borderDim)
            .frame(width: 1)
            .blendMode(.plusLighter)
    }

    @ViewBuilder
    private var pageContent: some View {
        switch app.currentPage {
        case .dashboard: DashboardView()
        case .history:   HistoryView()
        case .changes:   ChangesView()
        case .aiMonitor: AIMonitorView()
        }
    }
}

/// Sidebar 切换按钮 —— 放入 native toolbar 的 .navigation slot
private struct SidebarToggleButton: View {
    @Environment(AppState.self) private var app
    @State private var hover = false

    var body: some View {
        Button {
            app.toggleSidebar()
        } label: {
            Image(systemName: app.sidebarCollapsed ? "sidebar.left" : "sidebar.leading")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(hover ? .cyberGreen : .textSecondary)
                .frame(width: 28, height: 22)
                .contentShape(Rectangle())
                .animation(.easeOut(duration: 0.18), value: hover)
        }
        .buttonStyle(.borderless)
        .onHover { hover = $0 }
        .help("折叠/展开侧边栏 ⌘\\")
    }
}

/// Toolbar 中央的当前页面 breadcrumb
private struct BreadcrumbView: View {
    let page: Page

    var body: some View {
        HStack(spacing: 8) {
            Text("LUCY")
                .font(.tech(size: 10, weight: .bold))
                .tracking(2.4)
                .foregroundStyle(.cyberGreen.opacity(0.7))
            Text("/")
                .font(.tech(size: 10, weight: .regular))
                .foregroundStyle(.textDim)
            Text(page.title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.textSecondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(.white.opacity(0.025))
                .overlay(Capsule().stroke(.borderDim, lineWidth: 1))
        )
    }
}

/// Sidebar 背景：Liquid Glass + 暗色调 + 微妙的 cyber 网格 hint
private struct SidebarBackground: View {
    var body: some View {
        ZStack {
            Rectangle().fill(.regularMaterial)

            LinearGradient(
                colors: [
                    Color(red: 0.039, green: 0.055, blue: 0.094).opacity(0.65),
                    Color(red: 0.020, green: 0.030, blue: 0.060).opacity(0.78)
                ],
                startPoint: .top, endPoint: .bottom
            )

            Canvas { ctx, size in
                let spacing: CGFloat = 28
                let stroke = Color.cyberGreen.opacity(0.018)
                for x in stride(from: 0, to: size.width, by: spacing) {
                    ctx.fill(Path(CGRect(x: x, y: 0, width: 0.5, height: size.height)),
                             with: .color(stroke))
                }
                for y in stride(from: 0, to: size.height, by: spacing) {
                    ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 0.5)),
                             with: .color(stroke))
                }
            }

            RadialGradient(
                colors: [.cyberGreen.opacity(0.06), .clear],
                center: .topLeading, startRadius: 8, endRadius: 280
            )
            .blendMode(.plusLighter)
        }
    }
}

/// 主内容区背景：深 Void + 微妙的 vignette + scanlines
private struct MainCanvasBackground: View {
    var body: some View {
        ZStack {
            Color.bgVoid

            RadialGradient(
                colors: [.cyberGreen.opacity(0.04), .clear],
                center: .center, startRadius: 80, endRadius: 520
            )

            LinearGradient(
                colors: [.clear, .black.opacity(0.55)],
                startPoint: .center, endPoint: .bottom
            )

            Canvas { ctx, size in
                let dotsX = Int(size.width / 32)
                let dotsY = Int(size.height / 32)
                let color = GraphicsContext.Shading.color(.cyberGreen.opacity(0.06))
                for ix in 0...dotsX {
                    for iy in 0...dotsY {
                        let x = CGFloat(ix) * 32
                        let y = CGFloat(iy) * 32
                        ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 1.2, height: 1.2)),
                                 with: color)
                    }
                }
            }
            .blendMode(.plusLighter)
        }
        .ignoresSafeArea()
    }
}

/// 顶部仓库路径栏：升级版样式 + GitService 接通
struct RepoPathBar: View {
    @Environment(AppState.self) private var app
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 14) {
            Label {
                Text("REPO PATH")
                    .font(.tech(size: 10, weight: .bold))
                    .tracking(2.0)
            } icon: {
                Image(systemName: "folder.badge.gearshape")
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(.textDim)

            HStack(spacing: 8) {
                Image(systemName: "terminal")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(isFocused ? .cyberGreen : .textDim)

                TextField("/path/to/git/repo", text: Binding(
                    get: { app.repoPath },
                    set: { app.repoPath = $0 }
                ))
                .textFieldStyle(.plain)
                .font(.tech(size: 12))
                .focused($isFocused)
                .foregroundStyle(.textPrimary)
                .onSubmit { triggerLoadPath() }

                Button {
                    pickRepoFolder()
                } label: {
                    Image(systemName: "folder.fill.badge.plus")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.textDim)
                }
                .buttonStyle(.plain)
                .help("浏览选择仓库...")
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(.bgVoid.opacity(0.7))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(
                        isFocused
                          ? LinearGradient(colors: [.cyberGreen.opacity(0.6), .cyberCyan.opacity(0.4)],
                                            startPoint: .leading, endPoint: .trailing)
                          : LinearGradient(colors: [.borderDim, .borderDim],
                                            startPoint: .leading, endPoint: .trailing),
                        lineWidth: 1
                    )
            )
            .shadow(color: isFocused ? .cyberGreen.opacity(0.25) : .clear, radius: 8)
            .animation(.easeOut(duration: 0.2), value: isFocused)

            Button {
                triggerLoadPath()
            } label: {
                Label(app.isLoading ? "LOADING" : "LOAD", systemImage: app.isLoading ? "hourglass" : "arrow.right.circle")
                    .labelStyle(.titleAndIcon)
                    .font(.tech(size: 10, weight: .bold))
                    .tracking(2.0)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .tint(.cyberCyan)
            .disabled(app.isLoading || app.repoPath.trimmingCharacters(in: .whitespaces).isEmpty)

            Button {
                Task { await app.scanLocalRepos() }
            } label: {
                Label(app.isScanning ? "SCANNING" : "SCAN", systemImage: app.isScanning ? "hourglass" : "scope")
                    .labelStyle(.titleAndIcon)
                    .font(.tech(size: 10, weight: .bold))
                    .tracking(2.0)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .tint(.cyberYellow)
            .disabled(app.isScanning)
            .help("全盘扫描本地 git 项目")
            .popover(isPresented: Binding(
                get: { app.showRepoList },
                set: { app.showRepoList = $0 }
            ), arrowEdge: .bottom) {
                RepoListPopover()
                    .environment(app)
            }

            Button {
                Task { await app.refresh() }
            } label: {
                Label("REFRESH", systemImage: "arrow.clockwise")
                    .labelStyle(.titleAndIcon)
                    .font(.tech(size: 10, weight: .bold))
                    .tracking(2.0)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .tint(.cyberGreen)
            .disabled(!app.isLoaded)
            .help("重新加载当前仓库 (⌘R)")

            if case .failed(let msg) = app.loadState {
                HStack(spacing: 5) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.cyberRed)
                    Text(msg)
                        .font(.tech(size: 10))
                        .foregroundStyle(.cyberRed)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 11)
        .background(.thinMaterial)
        .overlay(alignment: .bottom) {
            LinearGradient(
                colors: [.borderDim, .cyberGreen.opacity(0.12), .borderDim],
                startPoint: .leading, endPoint: .trailing
            )
            .frame(height: 1)
        }
    }

    private func triggerLoadPath() {
        Task { await app.loadRepo() }
    }

    private func pickRepoFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.title = "选择 Git 仓库目录"
        panel.prompt = "选择"
        if panel.runModal() == .OK, let url = panel.url {
            app.repoPath = url.path
            triggerLoadPath()
        }
    }
}
