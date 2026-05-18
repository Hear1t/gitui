import SwiftUI

private let timelineColor = Color(red: 0.72, green: 0.35, blue: 0.52) // 暗粉色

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
                    .frame(maxWidth: .infinity)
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
        VStack(alignment: .leading, spacing: 6) {
            Text("CHANGED FILES · \(app.selectedCommitFiles.count)")
                .font(.tech(size: 9, weight: .bold))
                .tracking(2.0)
                .foregroundStyle(.textDim)

            FlowLayout(spacing: 6) {
                ForEach(app.selectedCommitFiles) { file in
                    HStack(spacing: 5) {
                        Circle()
                            .fill(file.status.tint.color)
                            .frame(width: 5, height: 5)
                            .shadow(color: file.status.tint.color, radius: 3)
                        Text(file.path)
                            .font(.tech(size: 10, weight: .medium))
                            .foregroundStyle(.textSecondary)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(file.status.tint.color.opacity(0.07))
                            .overlay(
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .stroke(file.status.tint.color.opacity(0.3), lineWidth: 1)
                            )
                    )
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bgPanel.opacity(0.4))
    }
}

/// 自动换行的 flow layout
private struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = layoutSubviews(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = layoutSubviews(proposal: proposal, subviews: subviews)
        for (idx, offset) in result.offsets.enumerated() {
            subviews[idx].place(at: CGPoint(x: bounds.minX + offset.x, y: bounds.minY + offset.y),
                                proposal: .unspecified)
        }
    }

    private func layoutSubviews(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, offsets: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var offsets: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            offsets.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            maxX = max(maxX, x - spacing)
        }

        return (CGSize(width: maxX, height: y + rowHeight), offsets)
    }
}

private struct CommitRow: View {
    @Environment(AppState.self) private var app
    let commit: GitCommit
    let isFirst: Bool
    let isLast: Bool
    @State private var hover = false

    var isSelected: Bool { app.selectedCommit?.hash == commit.hash }
    var isMerge: Bool { commit.parents.count > 1 }

    var body: some View {
        Button {
            app.selectCommit(commit)
        } label: {
            HStack(alignment: .top, spacing: 0) {
                timelineColumn
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 1) {
                    Text(commit.subject)
                        .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                        .foregroundStyle(isSelected ? .textPrimary : .textSecondary)
                        .lineLimit(1)
                    HStack(spacing: 5) {
                        Text(commit.shortHash)
                            .font(.tech(size: 9, weight: .bold))
                            .foregroundStyle(.cyberCyan.opacity(0.85))
                        Text("·")
                            .font(.tech(size: 9))
                            .foregroundStyle(.textDim)
                        Text(commit.author)
                            .font(.tech(size: 9))
                            .foregroundStyle(.textDim)
                            .lineLimit(1)
                        Text("·")
                            .font(.tech(size: 9))
                            .foregroundStyle(.textDim)
                        Text(commit.relativeDate)
                            .font(.tech(size: 9))
                            .foregroundStyle(.textDim)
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
                    .fill(isSelected ? .cyberGreen : .clear)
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
                    .fill(isFirst ? .clear : timelineColor.opacity(0.5))
                    .frame(width: 2)
                Rectangle()
                    .fill(isLast ? .clear : timelineColor.opacity(0.5))
                    .frame(width: 2)
            }

            Circle()
                .fill(isSelected ? (isMerge ? Color.cyberCyan : Color.cyberGreen) : timelineColor)
                .frame(width: 10, height: 10)
                .shadow(color: isSelected ? .cyberGreen.opacity(0.6) : timelineColor.opacity(0.4), radius: 4)
                .overlay(
                    Circle()
                        .stroke(.white.opacity(0.15), lineWidth: 1)
                )
        }
    }

    private var rowFill: Color {
        if isSelected { return .cyberGreen.opacity(0.06) }
        if hover { return .white.opacity(0.03) }
        return .clear
    }
}

private struct CommitHeader: View {
    let commit: GitCommit

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(commit.shortHash)
                    .font(.tech(size: 11, weight: .bold))
                    .foregroundStyle(.cyberCyan)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(
                        Capsule()
                            .fill(.cyberCyan.opacity(0.08))
                            .overlay(Capsule().stroke(.cyberCyan.opacity(0.3), lineWidth: 1))
                    )
                if commit.parents.count > 1 {
                    Text("MERGE")
                        .font(.tech(size: 9, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(.cyberYellow)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .stroke(.cyberYellow.opacity(0.4), lineWidth: 1)
                        )
                }
                Spacer()
            }
            Text(commit.subject)
                .font(.display(size: 16, weight: .semibold))
                .foregroundStyle(.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Text(commit.author)
                    .font(.tech(size: 10, weight: .medium))
                    .foregroundStyle(.textSecondary)
                Text("<\(commit.email)>")
                    .font(.tech(size: 10))
                    .foregroundStyle(.textDim)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text("·")
                    .font(.tech(size: 10))
                    .foregroundStyle(.textDim)
                Text(commit.date)
                    .font(.tech(size: 10))
                    .foregroundStyle(.textDim)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

private struct EmptyDiff: View {
    let label: String
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(.textDim)
            Text(label)
                .font(.tech(size: 11))
                .foregroundStyle(.textDim)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.bgVoid)
    }
}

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
        .foregroundStyle(.textDim)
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
