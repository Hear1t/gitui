import SwiftUI

struct DashboardView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        if let info = app.repoInfo {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    headlineRow(info: info)
                    HStack(alignment: .top, spacing: 16) {
                        branchCard(info: info)
                        remoteCard
                    }
                    branchListCard
                    languagesCard
                    recentCommitsCard
                }
                .padding(20)
            }
        } else if app.isLoading {
            ProgressOverlay(label: "扫描仓库中...")
        } else {
            EmptyStateView()
        }
    }

    // MARK: - 顶部大数字概览

    private func headlineRow(info: RepoInfo) -> some View {
        HStack(spacing: 14) {
            MetricCard(
                title: "未提交变更",
                value: "\(info.totalChanges)",
                accent: info.isClean ? .cyberGreen : .cyberYellow,
                subtitle: info.isClean ? "WORKING TREE CLEAN" : "\(info.stagedCount) staged · \(info.unstagedCount) unstaged · \(info.untrackedCount) untracked"
            )
            MetricCard(
                title: "提交总数",
                value: "\(app.commits.count)",
                accent: .cyberCyan,
                subtitle: "最近 200 条"
            )
            MetricCard(
                title: "分支",
                value: "\(app.branches.filter { !$0.isRemote }.count)",
                accent: .cyberGreen,
                subtitle: "\(app.branches.filter(\.isRemote).count) remotes"
            )
        }
    }

    // MARK: - 分支卡片

    private func branchCard(info: RepoInfo) -> some View {
        Card(title: "CURRENT BRANCH", icon: "arrow.triangle.branch") {
            HStack(spacing: 12) {
                Text(info.branch)
                    .font(.display(size: 22, weight: .bold))
                    .foregroundStyle(.cyberGreen)
                    .shadow(color: .cyberGreen.opacity(0.5), radius: 8)

                Spacer()

                if info.isClean {
                    StatusPill(label: "CLEAN", color: .cyberGreen)
                } else {
                    StatusPill(label: "DIRTY", color: .cyberYellow)
                }
            }

            Divider().overlay(.borderDim).padding(.vertical, 8)

            HStack(spacing: 18) {
                StatBlock(label: "Staged", value: "\(info.stagedCount)", color: .cyberGreen)
                StatBlock(label: "Unstaged", value: "\(info.unstagedCount)", color: .cyberYellow)
                StatBlock(label: "Untracked", value: "\(info.untrackedCount)", color: .cyberCyan)
            }
        }
    }

    // MARK: - 分支列表卡片

    private var branchListCard: some View {
        Card(title: "ALL BRANCHES", icon: "arrow.triangle.branch") {
            let localBranches = app.branches.filter { !$0.isRemote }
            let remoteBranches = app.branches.filter(\.isRemote)

            VStack(alignment: .leading, spacing: 4) {
                ForEach(localBranches) { branch in
                    BranchRow(branch: branch)
                }
                if !remoteBranches.isEmpty {
                    Divider().overlay(.borderDim).padding(.vertical, 4)
                    Text("REMOTE")
                        .font(.tech(size: 9, weight: .bold))
                        .tracking(2.0)
                        .foregroundStyle(.textSecondary)
                        .padding(.bottom, 2)
                    ForEach(remoteBranches.prefix(10)) { branch in
                        BranchRow(branch: branch)
                    }
                    if remoteBranches.count > 10 {
                        Text("... 还有 \(remoteBranches.count - 10) 个远程分支")
                            .font(.tech(size: 9))
                            .foregroundStyle(.textSecondary)
                    }
                }
            }
        }
    }

    // MARK: - 远程同步卡片

    private var remoteCard: some View {
        Card(title: "REMOTE SYNC", icon: "arrow.up.arrow.down") {
            let ab = app.aheadBehind
            HStack(spacing: 18) {
                StatBlock(label: "ahead", value: "↑ \(ab?.ahead ?? 0)", color: .cyberGreen)
                StatBlock(label: "behind", value: "↓ \(ab?.behind ?? 0)", color: .cyberRed)
                Spacer()
                if ab == nil || (ab?.ahead == 0 && ab?.behind == 0) {
                    StatusPill(label: "IN SYNC", color: .cyberGreen)
                } else if (ab?.ahead ?? 0) > 0 && (ab?.behind ?? 0) == 0 {
                    StatusPill(label: "AHEAD", color: .cyberCyan)
                } else if (ab?.behind ?? 0) > 0 && (ab?.ahead ?? 0) == 0 {
                    StatusPill(label: "BEHIND", color: .cyberRed)
                } else {
                    StatusPill(label: "DIVERGED", color: .cyberYellow)
                }
            }
        }
    }

    // MARK: - 语言分布

    private var languagesCard: some View {
        Card(title: "LANGUAGE COMPOSITION", icon: "chart.pie") {
            if app.languages.isEmpty {
                Text("暂无统计")
                    .font(.tech(size: 11))
                    .foregroundStyle(.textSecondary)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    GeometryReader { geo in
                        HStack(spacing: 0) {
                            ForEach(app.languages.prefix(8)) { lang in
                                Rectangle()
                                    .fill(Color(hex: lang.colorHex) ?? .cyberGreen)
                                    .frame(width: max(2, geo.size.width * (lang.percentage / 100)))
                            }
                        }
                    }
                    .frame(height: 8)
                    .clipShape(RoundedRectangle(cornerRadius: 4))

                    FlowGrid(items: Array(app.languages.prefix(10))) { lang in
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Color(hex: lang.colorHex) ?? .cyberGreen)
                                .frame(width: 7, height: 7)
                                .shadow(color: (Color(hex: lang.colorHex) ?? .cyberGreen).opacity(0.5), radius: 3)
                            Text(lang.name)
                                .font(.tech(size: 10.5, weight: .semibold))
                                .foregroundStyle(.textPrimary)
                            Text("\(lang.percentage, specifier: "%.1f")%")
                                .font(.tech(size: 10))
                                .foregroundStyle(.cyberCyan.opacity(0.8))
                        }
                    }
                }
            }
        }
    }

    // MARK: - 最近提交

    private var recentCommitsCard: some View {
        Card(title: "RECENT COMMITS", icon: "clock") {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(Array(app.commits.prefix(5).enumerated()), id: \.element.id) { idx, commit in
                    HStack(alignment: .center, spacing: 10) {
                        Circle()
                            .fill(TimelineColor.forIndex(idx).color)
                            .frame(width: 6, height: 6)
                            .shadow(color: TimelineColor.forIndex(idx).color.opacity(0.6), radius: 3)
                        Text(commit.shortHash)
                            .font(.tech(size: 10.5, weight: .bold))
                            .foregroundStyle(.cyberCyan)
                            .frame(width: 60, alignment: .leading)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(commit.subject)
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(.textPrimary)
                                .lineLimit(1)
                            Text("\(commit.author) · \(commit.relativeDate)")
                                .font(.tech(size: 9.5))
                                .foregroundStyle(.textSecondary)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 6)
                    if idx < min(4, app.commits.count - 1) {
                        Divider().overlay(.borderDim)
                    }
                }
            }
        }
    }
}

// MARK: - 复用小组件

private struct MetricCard: View {
    let title: String
    let value: String
    let accent: Color
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.tech(size: 9.5, weight: .bold))
                .tracking(2.0)
                .foregroundStyle(.textSecondary)
            Text(value)
                .font(.display(size: 36, weight: .bold))
                .foregroundStyle(accent)
                .shadow(color: accent.opacity(0.6), radius: 12)
            Text(subtitle)
                .font(.tech(size: 9, weight: .medium))
                .tracking(1.4)
                .foregroundStyle(.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(.bgCard.opacity(0.85))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(accent.opacity(0.30), lineWidth: 1)
                )
        )
        .shadow(color: accent.opacity(0.12), radius: 14, y: 4)
    }
}

private struct Card<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.cyberCyan.opacity(0.7))
                Text(title)
                    .font(.tech(size: 10.5, weight: .bold))
                    .tracking(2.2)
                    .foregroundStyle(.textSecondary)
            }
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(.bgCard.opacity(0.75))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(.borderDim, lineWidth: 1)
                )
        )
    }
}

private struct StatBlock: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased())
                .font(.tech(size: 9.5, weight: .semibold))
                .tracking(1.4)
                .foregroundStyle(.textSecondary)
            Text(value)
                .font(.display(size: 18, weight: .bold))
                .foregroundStyle(color)
                .shadow(color: color.opacity(0.3), radius: 4)
        }
    }
}

private struct StatusPill: View {
    let label: String
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 5, height: 5)
                .shadow(color: color, radius: 4)
            Text(label)
                .font(.tech(size: 9, weight: .bold))
                .tracking(1.5)
                .foregroundStyle(color)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(color.opacity(0.10))
                .overlay(Capsule().stroke(color.opacity(0.40), lineWidth: 1))
        )
    }
}

private struct FlowGrid<Item: Identifiable, ItemView: View>: View {
    let items: [Item]
    @ViewBuilder var content: (Item) -> ItemView

    var body: some View {
        let columns = [GridItem(.adaptive(minimum: 120), spacing: 10)]
        LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
            ForEach(items) { content($0) }
        }
    }
}

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "scope")
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(.cyberCyan.opacity(0.7))
                .shadow(color: .cyberCyan.opacity(0.5), radius: 16)
            Text("尚未加载仓库")
                .font(.display(size: 18, weight: .semibold))
                .foregroundStyle(.white)
            Text("在顶部输入框中粘贴一个本地 git 仓库路径，然后按 ↵ 或点 LOAD")
                .font(.tech(size: 11))
                .foregroundStyle(.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ProgressOverlay: View {
    let label: String
    var body: some View {
        VStack(spacing: 12) {
            ProgressView()
                .progressViewStyle(.circular)
                .tint(.cyberGreen)
                .scaleEffect(0.9)
            Text(label)
                .font(.tech(size: 10, weight: .semibold))
                .tracking(2.0)
                .foregroundStyle(.cyberGreen)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct BranchRow: View {
    @Environment(AppState.self) private var app
    let branch: GitBranch
    @State private var hover = false

    var isCurrent: Bool { branch.name == app.selectedBranch }

    var body: some View {
        Button {
            if !isCurrent && !branch.isRemote {
                Task { await app.switchBranch(branch) }
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: isCurrent ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(isCurrent ? .cyberGreen : .textSecondary)
                Text(branch.name)
                    .font(.tech(size: 11, weight: isCurrent ? .bold : .regular))
                    .foregroundStyle(isCurrent ? .cyberGreen : .textPrimary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer()
                if isCurrent {
                    Text("CURRENT")
                        .font(.tech(size: 8, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(.cyberGreen)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(.cyberGreen.opacity(0.12))
                                .overlay(Capsule().stroke(.cyberGreen.opacity(0.3), lineWidth: 1))
                        )
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 5)
                    .fill(hover && !isCurrent && !branch.isRemote ? .white.opacity(0.05) : .clear)
            )
        }
        .buttonStyle(.plain)
        .disabled(branch.isRemote)
        .onHover { hover = $0 }
    }
}

// MARK: - Hex color helper

extension Color {
    init?(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let val = UInt64(s, radix: 16) else { return nil }
        let r = Double((val >> 16) & 0xff) / 255.0
        let g = Double((val >> 8)  & 0xff) / 255.0
        let b = Double(val & 0xff)         / 255.0
        self = Color(red: r, green: g, blue: b)
    }
}
