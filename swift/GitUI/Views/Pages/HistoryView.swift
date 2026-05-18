import SwiftUI

struct HistoryView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        if app.repoInfo == nil && !app.isLoading {
            EmptyStateView()
        } else if app.isLoading {
            ProgressOverlay(label: "加载提交历史...")
        } else {
            HSplitView {
                commitList
                    .frame(minWidth: 280, idealWidth: 340, maxWidth: 460)
                commitDetail
                    .frame(minWidth: 300, maxWidth: .infinity)
            }
        }
    }

    private var commitList: some View {
        VStack(spacing: 0) {
            ListHeader(icon: "list.bullet.indent", title: "COMMITS · \(app.commits.count)")

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(app.commits.enumerated()), id: \.element.id) { idx, commit in
                            CommitRow(
                                commit: commit,
                                index: idx,
                                isFirst: idx == 0,
                                isLast: idx == app.commits.count - 1
                            )
                            .id(commit.id)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .onChange(of: app.selectedCommit) { _, new in
                    if let id = new?.id {
                        withAnimation { proxy.scrollTo(id, anchor: .center) }
                    }
                }
            }
        }
        .background(.bgPanel.opacity(0.7))
    }

    private var commitDetail: some View {
        VStack(spacing: 0) {
            if let commit = app.selectedCommit {
                CommitHeader(commit: commit)
                Divider().overlay(.borderDim)
                if !app.selectedCommitFiles.isEmpty {
                    fileSection
                    Divider().overlay(.borderDim)
                }
                DiffViewer(diff: app.selectedCommitDiff)
            } else {
                EmptyDiff(label: "选择左侧任意一个 commit 查看 diff")
            }
        }
        .background(.bgVoid)
    }

    private var fileSection: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                Text("CHANGED FILES · \(app.selectedCommitFiles.count)")
                    .font(.tech(size: 9, weight: .bold))
                    .tracking(2.0)
                    .foregroundStyle(.textSecondary)

                WrappingHStack(spacing: 6) {
                    ForEach(app.selectedCommitFiles) { file in
                        FileTag(file: file)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .frame(maxHeight: 120)
        .background(.bgPanel.opacity(0.4))
    }
}

private struct FileTag: View {
    let file: CommitFile

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(file.status.tint.color)
                .frame(width: 5, height: 5)
                .shadow(color: file.status.tint.color, radius: 3)
            Text(file.path.split(separator: "/").last.map(String.init) ?? file.path)
                .font(.tech(size: 10, weight: .medium))
                .foregroundStyle(.textPrimary)
                .lineLimit(1)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(file.status.tint.color.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .stroke(file.status.tint.color.opacity(0.35), lineWidth: 1)
                )
        )
        .help(file.path)
    }
}

/// 简易 wrapping HStack — 用 GeometryReader 测量宽度后手动换行
private struct WrappingHStack: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? 600
        return layoutPass(maxWidth: maxW, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = layoutPass(maxWidth: bounds.width, subviews: subviews)
        for (i, pt) in result.offsets.enumerated() {
            subviews[i].place(at: CGPoint(x: bounds.minX + pt.x, y: bounds.minY + pt.y),
                              proposal: .unspecified)
        }
    }

    private func layoutPass(maxWidth: CGFloat, subviews: Subviews) -> (size: CGSize, offsets: [CGPoint]) {
        var offsets: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowH: CGFloat = 0
        var totalW: CGFloat = 0

        for sub in subviews {
            let s = sub.sizeThatFits(.unspecified)
            if x + s.width > maxWidth && x > 0 {
                x = 0
                y += rowH + spacing
                rowH = 0
            }
            offsets.append(CGPoint(x: x, y: y))
            rowH = max(rowH, s.height)
            x += s.width + spacing
            totalW = max(totalW, x - spacing)
        }
        return (CGSize(width: totalW, height: y + rowH), offsets)
    }
}

// MARK: - CommitRow 带三色时间线

private struct CommitRow: View {
    @Environment(AppState.self) private var app
    let commit: GitCommit
    let index: Int
    let isFirst: Bool
    let isLast: Bool
    @State private var hover = false

    var isSelected: Bool { app.selectedCommit?.hash == commit.hash }
    var isMerge: Bool { commit.parents.count > 1 }
    var tlColor: TimelineColor { .forIndex(index) }

    var body: some View {
        Button {
            app.selectCommit(commit)
        } label: {
            HStack(alignment: .top, spacing: 0) {
                timelineColumn
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 2) {
                    Text(commit.subject)
                        .font(.system(size: 12.5, weight: isSelected ? .bold : .medium))
                        .foregroundStyle(isSelected ? .white : .textPrimary)
                        .lineLimit(1)
                    HStack(spacing: 5) {
                        Text(commit.shortHash)
                            .font(.tech(size: 9.5, weight: .bold))
                            .foregroundStyle(.cyberCyan)
                        Text("·")
                            .foregroundStyle(.textDim)
                        Text(commit.author)
                            .font(.tech(size: 9.5))
                            .foregroundStyle(.textSecondary)
                            .lineLimit(1)
                        Text("·")
                            .foregroundStyle(.textDim)
                        Text(commit.relativeDate)
                            .font(.tech(size: 9.5))
                            .foregroundStyle(.textSecondary)
                    }
                }
                .padding(.leading, 4)
                .padding(.vertical, 8)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .background(rowFill)
            .overlay(
                Rectangle()
                    .fill(isSelected ? tlColor.color : .clear)
                    .frame(width: 2),
                alignment: .leading
            )
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
    }

    private var timelineColumn: some View {
        ZStack {
            VStack(spacing: 0) {
                Rectangle()
                    .fill(isFirst ? .clear : TimelineColor.forIndex(index - 1).color.opacity(0.45))
                    .frame(width: 2)
                Rectangle()
                    .fill(isLast ? .clear : tlColor.color.opacity(0.45))
                    .frame(width: 2)
            }

            ZStack {
                Circle()
                    .fill(isSelected ? tlColor.color : tlColor.color.opacity(0.8))
                    .frame(width: 10, height: 10)
                    .shadow(color: tlColor.color.opacity(isSelected ? 0.7 : 0.4), radius: isSelected ? 6 : 3)
                if isMerge {
                    Circle()
                        .stroke(.white.opacity(0.4), lineWidth: 1.5)
                        .frame(width: 10, height: 10)
                } else {
                    Circle()
                        .stroke(.white.opacity(0.15), lineWidth: 1)
                        .frame(width: 10, height: 10)
                }
            }
        }
    }

    private var rowFill: Color {
        if isSelected { return tlColor.color.opacity(0.08) }
        if hover { return .white.opacity(0.04) }
        return .clear
    }
}

// MARK: - CommitHeader

private struct CommitHeader: View {
    let commit: GitCommit

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(commit.shortHash)
                    .font(.tech(size: 12, weight: .bold))
                    .foregroundStyle(.cyberCyan)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(
                        Capsule()
                            .fill(.cyberCyan.opacity(0.10))
                            .overlay(Capsule().stroke(.cyberCyan.opacity(0.35), lineWidth: 1))
                    )
                if commit.parents.count > 1 {
                    Text("MERGE")
                        .font(.tech(size: 9, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(.cyberYellow)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .stroke(.cyberYellow.opacity(0.4), lineWidth: 1)
                        )
                }
                Spacer()
            }
            Text(commit.subject)
                .font(.display(size: 17, weight: .bold))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Image(systemName: "person.fill")
                    .font(.system(size: 9))
                    .foregroundStyle(.cyberGreen.opacity(0.7))
                Text(commit.author)
                    .font(.tech(size: 10.5, weight: .semibold))
                    .foregroundStyle(.textPrimary)
                Text("<\(commit.email)>")
                    .font(.tech(size: 10))
                    .foregroundStyle(.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer()
                Image(systemName: "calendar")
                    .font(.system(size: 9))
                    .foregroundStyle(.cyberCyan.opacity(0.7))
                Text(commit.date)
                    .font(.tech(size: 10))
                    .foregroundStyle(.textSecondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(.bgPanel.opacity(0.3))
    }
}

// MARK: - 空状态

private struct EmptyDiff: View {
    let label: String
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(.textDim)
            Text(label)
                .font(.tech(size: 11))
                .foregroundStyle(.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.bgVoid)
    }
}

// MARK: - ListHeader 复用

struct ListHeader: View {
    let icon: String
    let title: String
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
            Text(title)
                .font(.tech(size: 10, weight: .bold))
                .tracking(2.0)
            Spacer()
        }
        .foregroundStyle(.textSecondary)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.bgPanel.opacity(0.6))
        .overlay(alignment: .bottom) {
            Divider().overlay(.borderDim)
        }
    }
}

extension GitTint {
    var color: Color {
        switch self {
        case .green:  return .cyberGreen
        case .cyan:   return .cyberCyan
        case .yellow: return .cyberYellow
        case .red:    return .cyberRed
        case .dim:    return .textDim
        }
    }
}
