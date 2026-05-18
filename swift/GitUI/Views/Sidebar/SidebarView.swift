import SwiftUI

struct SidebarView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.top, app.sidebarCollapsed ? 10 : 0)

            navSection
                .padding(.top, app.sidebarCollapsed ? 6 : 4)

            Spacer(minLength: 0)

            footer
                .padding(.horizontal, app.sidebarCollapsed ? 0 : 12)
                .padding(.bottom, 14)
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    @ViewBuilder
    private var header: some View {
        ZStack {
            if app.sidebarCollapsed {
                LucyAvatarMini()
                    .transition(.scale(scale: 0.82).combined(with: .opacity))
            } else {
                LucyHeader()
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var navSection: some View {
        VStack(alignment: .leading, spacing: 3) {
            if !app.sidebarCollapsed {
                Text("WORKSPACE")
                    .font(.tech(size: 9, weight: .bold))
                    .tracking(2.6)
                    .foregroundStyle(.textDim)
                    .padding(.horizontal, 14)
                    .padding(.top, 16)
                    .padding(.bottom, 4)
                    .transition(.opacity)
            }

            ForEach(Page.allCases) { page in
                NavButton(page: page)
            }
        }
        .padding(.horizontal, app.sidebarCollapsed ? 8 : 8)
    }

    @ViewBuilder
    private var footer: some View {
        if app.sidebarCollapsed {
            CompactStatusDot()
                .transition(.opacity)
        } else {
            ConnectedBadge()
                .transition(.opacity)
        }
    }
}

private struct NavButton: View {
    @Environment(AppState.self) private var app
    let page: Page
    @State private var hover = false
    @State private var pressed = false

    var isActive: Bool { app.currentPage == page }
    var collapsed: Bool { app.sidebarCollapsed }

    var body: some View {
        Button {
            app.currentPage = page
        } label: {
            HStack(spacing: collapsed ? 0 : 11) {
                ZStack {
                    if isActive {
                        Capsule()
                            .fill(.cyberGreen)
                            .frame(width: 3, height: collapsed ? 22 : 16)
                            .shadow(color: .cyberGreen, radius: 4)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .frame(width: collapsed ? 0 : 4, alignment: .leading)
                .opacity(collapsed ? 0 : 1)

                Image(systemName: page.symbolName)
                    .font(.system(size: collapsed ? 17 : 14, weight: .medium))
                    .symbolRenderingMode(.hierarchical)
                    .frame(width: collapsed ? 44 : 18, height: collapsed ? 44 : 18)

                if !collapsed {
                    Text(page.title)
                        .font(.system(size: 13, weight: isActive ? .semibold : .medium))
                    Spacer(minLength: 0)
                }
            }
            .padding(.horizontal, collapsed ? 0 : 8)
            .padding(.vertical, collapsed ? 0 : 6)
            .frame(maxWidth: .infinity, alignment: collapsed ? .center : .leading)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(backgroundFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .stroke(borderColor, lineWidth: 0.8)
            )
            .foregroundStyle(textColor)
            .scaleEffect(pressed ? 0.97 : 1.0)
        }
        .buttonStyle(.plain)
        .help(page.title)
        .onHover { h in
            withAnimation(.spring(response: 0.28, dampingFraction: 0.7)) {
                hover = h
            }
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !pressed {
                        withAnimation(.spring(response: 0.18, dampingFraction: 0.8)) {
                            pressed = true
                        }
                    }
                }
                .onEnded { _ in
                    withAnimation(.spring(response: 0.22, dampingFraction: 0.7)) {
                        pressed = false
                    }
                }
        )
    }

    private var backgroundFill: Color {
        if isActive { return .cyberGreen.opacity(0.10) }
        if hover { return .white.opacity(0.045) }
        return .clear
    }

    private var borderColor: Color {
        if isActive { return .cyberGreen.opacity(0.30) }
        if hover { return .white.opacity(0.08) }
        return .clear
    }

    private var textColor: Color {
        if isActive { return .cyberGreen }
        if hover { return .textPrimary }
        return .textSecondary
    }
}

/// 展开模式：152px 高的 Lucy 大图英雄区
private struct LucyHeader: View {
    @State private var glow = false

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Image("Lucy")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(height: 158)
                .clipped()
                .saturation(0.95)
                .brightness(-0.04)

            LinearGradient(
                colors: [
                    .black.opacity(0.0),
                    .black.opacity(0.25),
                    .black.opacity(0.78)
                ],
                startPoint: .top, endPoint: .bottom
            )

            Canvas { ctx, size in
                let spacing: CGFloat = 22
                let stroke = Color.cyberGreen.opacity(0.05)
                for x in stride(from: 0, to: size.width, by: spacing) {
                    ctx.fill(Path(CGRect(x: x, y: 0, width: 0.5, height: size.height)),
                             with: .color(stroke))
                }
                for y in stride(from: 0, to: size.height, by: spacing) {
                    ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 0.5)),
                             with: .color(stroke))
                }
            }
            .blendMode(.screen)

            RadialGradient(
                colors: [.cyberGreen.opacity(glow ? 0.18 : 0.08), .clear],
                center: .topTrailing, startRadius: 4, endRadius: 110
            )
            .blendMode(.plusLighter)

            VStack(alignment: .leading, spacing: 3) {
                Text("LUCY")
                    .font(.display(size: 26, weight: .bold))
                    .tracking(4.5)
                    .foregroundStyle(.white)
                    .shadow(color: .cyberGreen.opacity(glow ? 0.7 : 0.5), radius: 14, x: 0, y: 0)
                    .shadow(color: .cyberCyan.opacity(0.3), radius: 22, x: 0, y: 0)

                HStack(spacing: 6) {
                    Rectangle()
                        .fill(.cyberGreen)
                        .frame(width: 6, height: 1)
                    Text("GIT VISUALIZER")
                        .font(.tech(size: 9, weight: .semibold))
                        .tracking(2.3)
                        .foregroundStyle(.white.opacity(0.85))
                }
            }
            .padding(.bottom, 14)
            .padding(.leading, 28)

            HStack(spacing: 4) {
                Circle().fill(.cyberYellow).frame(width: 5, height: 5)
                    .shadow(color: .cyberYellow.opacity(glow ? 0.8 : 0.4), radius: 4)
                Text("IDLE")
                    .font(.tech(size: 9, weight: .semibold))
                    .tracking(1.8)
                    .foregroundStyle(.cyberYellow)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(
                RoundedRectangle(cornerRadius: 4)
                    .fill(.cyberYellow.opacity(0.10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(.cyberYellow.opacity(0.45), lineWidth: 1)
                    )
            )
            .padding(10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        }
        .frame(height: 158)
        .clipped()
        .onAppear {
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
                glow = true
            }
        }
    }
}

/// 折叠模式：38px 圆形头像
private struct LucyAvatarMini: View {
    @State private var ring = false
    var body: some View {
        ZStack {
            Image("Lucy")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 40, height: 40)
                .clipShape(Circle())

            Circle()
                .stroke(.cyberGreen.opacity(ring ? 0.7 : 0.4), lineWidth: 1.5)
                .frame(width: 40, height: 40)

            Circle()
                .stroke(.cyberGreen.opacity(0.18), lineWidth: 1)
                .frame(width: ring ? 50 : 44, height: ring ? 50 : 44)
                .opacity(ring ? 0 : 1)
        }
        .shadow(color: .cyberGreen.opacity(0.35), radius: 10)
        .onAppear {
            withAnimation(.easeOut(duration: 2.0).repeatForever(autoreverses: false)) {
                ring = true
            }
        }
    }
}

private struct ConnectedBadge: View {
    @State private var pulse = false
    var body: some View {
        HStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(.cyberGreen)
                    .frame(width: 6, height: 6)
                    .shadow(color: .cyberGreen, radius: pulse ? 8 : 4)
                Circle()
                    .stroke(.cyberGreen.opacity(0.5), lineWidth: 1)
                    .frame(width: pulse ? 14 : 8, height: pulse ? 14 : 8)
                    .opacity(pulse ? 0 : 1)
            }
            Text("CONNECTED")
                .font(.tech(size: 9, weight: .semibold))
                .tracking(2.2)
                .foregroundStyle(.cyberGreen)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(.cyberGreen.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(.cyberGreen.opacity(0.22), lineWidth: 1)
                )
        )
        .onAppear {
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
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
            .help("CONNECTED")
            .onAppear {
                withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                    pulse = true
                }
            }
    }
}
