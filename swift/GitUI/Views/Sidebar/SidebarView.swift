import SwiftUI

struct SidebarView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: 28)

            ZStack {
                if app.sidebarCollapsed {
                    LucyAvatarMini()
                        .padding(.top, 4)
                        .padding(.bottom, 14)
                        .transition(.scale(scale: 0.85).combined(with: .opacity))
                } else {
                    LucyHeader()
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity)

            navSection
                .padding(.top, app.sidebarCollapsed ? 4 : 0)

            Spacer()

            if !app.sidebarCollapsed {
                ConnectedBadge()
                    .padding(.horizontal, 12)
                    .padding(.bottom, 12)
                    .transition(.opacity)
            } else {
                CompactStatusDot()
                    .padding(.bottom, 14)
                    .transition(.opacity)
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    @ViewBuilder
    private var navSection: some View {
        VStack(alignment: .leading, spacing: 2) {
            if !app.sidebarCollapsed {
                Text("WORKSPACE")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(2.4)
                    .foregroundStyle(.textDim)
                    .padding(.horizontal, 14)
                    .padding(.top, 14)
                    .padding(.bottom, 6)
                    .transition(.opacity)
            }

            ForEach(Page.allCases) { page in
                NavButton(page: page)
            }
        }
        .padding(.horizontal, app.sidebarCollapsed ? 8 : 8)
    }
}

private struct NavButton: View {
    @Environment(AppState.self) private var app
    let page: Page
    @State private var isHovering = false

    var isActive: Bool { app.currentPage == page }
    var collapsed: Bool { app.sidebarCollapsed }

    var body: some View {
        Button {
            app.currentPage = page
        } label: {
            HStack(spacing: collapsed ? 0 : 12) {
                Image(systemName: page.symbolName)
                    .font(.system(size: collapsed ? 18 : 15, weight: .medium))
                    .symbolRenderingMode(.hierarchical)
                    .frame(width: collapsed ? 44 : 18, height: collapsed ? 44 : 18)

                if !collapsed {
                    Text(page.title)
                        .font(.system(size: 13, weight: .medium))
                    Spacer(minLength: 0)
                }
            }
            .padding(.horizontal, collapsed ? 0 : 10)
            .padding(.vertical, collapsed ? 0 : 6)
            .frame(maxWidth: .infinity, alignment: collapsed ? .center : .leading)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(backgroundFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(borderColor, lineWidth: isActive ? 1 : 0.5)
            )
            .foregroundStyle(textColor)
        }
        .buttonStyle(.plain)
        .help(page.title)
        .onHover { isHovering = $0 }
    }

    private var backgroundFill: Color {
        if isActive { return .cyberGreen.opacity(0.08) }
        if isHovering { return .white.opacity(0.04) }
        return .clear
    }

    private var borderColor: Color {
        if isActive { return .cyberGreen.opacity(0.28) }
        if isHovering { return .white.opacity(0.06) }
        return .clear
    }

    private var textColor: Color {
        if isActive { return .cyberGreen }
        if isHovering { return .textPrimary }
        return .textSecondary
    }
}

private struct LucyHeader: View {
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Image("Lucy")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(height: 152)
                .clipped()

            LinearGradient(
                colors: [.black.opacity(0.0), .black.opacity(0.45), .bgPanel],
                startPoint: .top, endPoint: .bottom
            )

            Canvas { ctx, size in
                let spacing: CGFloat = 22
                for x in stride(from: 0, to: size.width, by: spacing) {
                    ctx.fill(Path(CGRect(x: x, y: 0, width: 0.5, height: size.height)),
                             with: .color(.cyberGreen.opacity(0.05)))
                }
                for y in stride(from: 0, to: size.height, by: spacing) {
                    ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 0.5)),
                             with: .color(.cyberGreen.opacity(0.05)))
                }
            }
            .blendMode(.screen)

            VStack(alignment: .leading, spacing: 2) {
                Text("LUCY")
                    .font(.display(size: 26, weight: .bold))
                    .tracking(4.0)
                    .foregroundStyle(.white)
                    .shadow(color: .cyberGreen.opacity(0.55), radius: 14, x: 0, y: 0)
                Text("GIT VISUALIZER")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(2.0)
                    .foregroundStyle(.white.opacity(0.78))
            }
            .padding(.bottom, 12)
            .padding(.leading, 14)

            HStack(spacing: 4) {
                Circle().fill(.cyberYellow).frame(width: 5, height: 5)
                Text("IDLE")
                    .font(.tech(size: 9, weight: .semibold))
                    .tracking(1.6)
                    .foregroundStyle(.cyberYellow)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(
                RoundedRectangle(cornerRadius: 3)
                    .fill(.cyberYellow.opacity(0.10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 3)
                            .stroke(.cyberYellow.opacity(0.4), lineWidth: 1)
                    )
            )
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        }
        .frame(height: 152)
        .clipped()
    }
}

private struct LucyAvatarMini: View {
    var body: some View {
        Image("Lucy")
            .resizable()
            .aspectRatio(contentMode: .fill)
            .frame(width: 38, height: 38)
            .clipShape(Circle())
            .overlay(
                Circle()
                    .stroke(.cyberGreen.opacity(0.5), lineWidth: 1.5)
            )
            .shadow(color: .cyberGreen.opacity(0.35), radius: 10)
    }
}

private struct ConnectedBadge: View {
    @State private var pulse = false
    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(.cyberGreen)
                .frame(width: 6, height: 6)
                .shadow(color: .cyberGreen, radius: pulse ? 6 : 3)
                .scaleEffect(pulse ? 1.15 : 1.0)
                .animation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true), value: pulse)
            Text("CONNECTED")
                .font(.tech(size: 9, weight: .semibold))
                .tracking(2.0)
                .foregroundStyle(.cyberGreen)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 5)
                .fill(.cyberGreen.opacity(0.04))
                .overlay(
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(.cyberGreen.opacity(0.2), lineWidth: 1)
                )
        )
        .onAppear { pulse = true }
    }
}

private struct CompactStatusDot: View {
    @State private var pulse = false
    var body: some View {
        Circle()
            .fill(.cyberGreen)
            .frame(width: 6, height: 6)
            .shadow(color: .cyberGreen, radius: pulse ? 6 : 3)
            .scaleEffect(pulse ? 1.2 : 1.0)
            .animation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true), value: pulse)
            .help("CONNECTED")
            .onAppear { pulse = true }
    }
}
