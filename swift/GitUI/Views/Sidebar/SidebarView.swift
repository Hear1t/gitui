import SwiftUI

struct SidebarView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        VStack(spacing: 0) {
            if app.sidebarCollapsed {
                LucyAvatarMini()
                    .padding(.top, 18)
                    .padding(.bottom, 16)
            } else {
                LucyHeader()
            }

            navSection

            Spacer()

            if !app.sidebarCollapsed {
                ConnectedBadge()
                    .padding(.horizontal, 12)
                    .padding(.bottom, 12)
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color.bgPanel.opacity(0.6))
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
            }

            ForEach(Page.allCases) { page in
                NavButton(page: page)
            }
        }
        .padding(.horizontal, app.sidebarCollapsed ? 6 : 8)
    }
}

private struct NavButton: View {
    @Environment(AppState.self) private var app
    let page: Page

    var isActive: Bool { app.currentPage == page }
    var collapsed: Bool { app.sidebarCollapsed }

    var body: some View {
        Button {
            app.currentPage = page
        } label: {
            HStack(spacing: collapsed ? 0 : 12) {
                Image(systemName: page.symbolName)
                    .font(.system(size: 16, weight: .medium))
                    .frame(width: collapsed ? 44 : 18, height: collapsed ? 44 : 18)
                if !collapsed {
                    Text(page.title)
                        .font(.system(size: 13, weight: .medium))
                    Spacer(minLength: 0)
                }
            }
            .padding(.horizontal, collapsed ? 0 : 12)
            .padding(.vertical, collapsed ? 0 : 8)
            .frame(maxWidth: .infinity, alignment: collapsed ? .center : .leading)
            .background(
                RoundedRectangle(cornerRadius: 7)
                    .fill(isActive ? Color.cyberGreen.opacity(0.08) : .clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7)
                    .stroke(isActive ? Color.cyberGreen.opacity(0.25) : .clear, lineWidth: 1)
            )
            .foregroundStyle(isActive ? Color.cyberGreen : Color.textSecondary)
        }
        .buttonStyle(.plain)
        .help(page.title)
    }
}

private struct LucyHeader: View {
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(
                colors: [Color(red: 0.102, green: 0.122, blue: 0.180), Color.bgPanel],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )

            Canvas { ctx, size in
                for x in stride(from: 0, to: size.width, by: 20) {
                    let path = Path(CGRect(x: x, y: 0, width: 1, height: size.height))
                    ctx.fill(path, with: .color(.cyberGreen.opacity(0.03)))
                }
                for y in stride(from: 0, to: size.height, by: 20) {
                    let path = Path(CGRect(x: 0, y: y, width: size.width, height: 1))
                    ctx.fill(path, with: .color(.cyberGreen.opacity(0.03)))
                }
            }

            LinearGradient(
                colors: [.clear, Color.bgPanel],
                startPoint: .center, endPoint: .bottom
            )
            .allowsHitTesting(false)

            VStack(alignment: .leading, spacing: 2) {
                Text("LUCY")
                    .font(.display(size: 24, weight: .bold))
                    .tracking(3.5)
                    .foregroundStyle(.white)
                    .shadow(color: .cyberGreen.opacity(0.45), radius: 12, x: 0, y: 0)
                Text("GIT VISUALIZER")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(2.0)
                    .foregroundStyle(.textSecondary)
            }
            .padding(.bottom, 12)
            .padding(.leading, 14)

            HStack(spacing: 4) {
                Circle()
                    .fill(Color.cyberYellow)
                    .frame(width: 5, height: 5)
                Text("IDLE")
                    .font(.tech(size: 9, weight: .semibold))
                    .tracking(1.6)
                    .foregroundStyle(.cyberYellow)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color.cyberYellow.opacity(0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 3)
                            .stroke(Color.cyberYellow.opacity(0.35), lineWidth: 1)
                    )
            )
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        }
        .frame(height: 132)
        .clipped()
    }
}

private struct LucyAvatarMini: View {
    var body: some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [Color(red: 1.0, green: 0.37, blue: 0.62), Color(red: 0.69, green: 0.19, blue: 0.38)],
                    center: .topLeading, startRadius: 1, endRadius: 32
                )
            )
            .frame(width: 36, height: 36)
            .overlay(Circle().stroke(Color.cyberGreen.opacity(0.4), lineWidth: 1))
            .shadow(color: .cyberGreen.opacity(0.25), radius: 10)
    }
}

private struct ConnectedBadge: View {
    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(Color.cyberGreen)
                .frame(width: 6, height: 6)
                .shadow(color: .cyberGreen, radius: 4)
            Text("CONNECTED")
                .font(.tech(size: 9, weight: .semibold))
                .tracking(2.0)
                .foregroundStyle(.cyberGreen)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 5)
                .fill(Color.cyberGreen.opacity(0.04))
                .overlay(
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(Color.cyberGreen.opacity(0.18), lineWidth: 1)
                )
        )
    }
}
