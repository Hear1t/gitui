import SwiftUI

struct ChangesView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        if app.repoInfo == nil && !app.isLoading {
            EmptyStateView()
        } else if app.isLoading {
            ProgressOverlay(label: "读取工作区状态...")
        } else if app.statusFiles.isEmpty {
            CleanWorkingTreeView()
        } else {
            HSplitView {
                fileList
                    .frame(minWidth: 280, idealWidth: 340, maxWidth: 460)
                fileDetail
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var fileList: some View {
        VStack(spacing: 0) {
            ListHeader(icon: "doc.on.doc", title: "FILES · \(app.statusFiles.count)")

            ScrollView {
                LazyVStack(spacing: 1, pinnedViews: [.sectionHeaders]) {
                    Section {
                        ForEach(stagedFiles) { file in
                            FileRow(file: file)
                        }
                    } header: {
                        SectionHeader(label: "STAGED · \(stagedFiles.count)", color: .cyberGreen)
                    }

                    Section {
                        ForEach(unstagedFiles) { file in
                            FileRow(file: file)
                        }
                    } header: {
                        SectionHeader(label: "UNSTAGED · \(unstagedFiles.count)", color: .cyberYellow)
                    }

                    if !untrackedFiles.isEmpty {
                        Section {
                            ForEach(untrackedFiles) { file in
                                FileRow(file: file)
                            }
                        } header: {
                            SectionHeader(label: "UNTRACKED · \(untrackedFiles.count)", color: .cyberCyan)
                        }
                    }
                }
                .padding(.bottom, 4)
            }
        }
        .background(.bgPanel.opacity(0.7))
    }

    private var fileDetail: some View {
        VStack(spacing: 0) {
            if let file = app.selectedChangeFile {
                FileHeader(file: file)
                Divider().overlay(.borderDim)
                if file.status == .untracked {
                    UntrackedHint(path: file.path)
                } else {
                    DiffViewer(diff: app.selectedChangeDiff)
                }
            } else {
                EmptyState(label: "选择左侧任意一个文件查看 diff")
            }
        }
        .background(.bgVoid)
    }

    private var stagedFiles: [FileChange] {
        app.statusFiles.filter { $0.staged && $0.status != .untracked }
    }

    private var unstagedFiles: [FileChange] {
        app.statusFiles.filter { !$0.staged && $0.status != .untracked }
    }

    private var untrackedFiles: [FileChange] {
        app.statusFiles.filter { $0.status == .untracked }
    }
}

private struct FileRow: View {
    @Environment(AppState.self) private var app
    let file: FileChange
    @State private var hover = false

    var isSelected: Bool { app.selectedChangeFile?.id == file.id }

    var body: some View {
        Button {
            app.selectChangeFile(file)
        } label: {
            HStack(spacing: 9) {
                Image(systemName: iconName)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(file.status.tint.color)
                    .frame(width: 14)
                Text(file.path)
                    .font(.tech(size: 11, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? .textPrimary : .textSecondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(rowFill)
            .overlay(
                Rectangle()
                    .fill(file.status.tint.color)
                    .frame(width: 2)
                    .opacity(isSelected ? 1 : 0),
                alignment: .leading
            )
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
    }

    private var iconName: String {
        switch file.status {
        case .added, .addedModified: return "plus.square"
        case .modified, .modifiedStaged, .modifiedBoth: return "pencil"
        case .deleted, .deletedStaged: return "minus.square"
        case .renamed: return "arrow.right.square"
        case .untracked: return "questionmark.square"
        case .changed: return "square"
        }
    }

    private var rowFill: Color {
        if isSelected { return file.status.tint.color.opacity(0.10) }
        if hover { return .white.opacity(0.03) }
        return .clear
    }
}

private struct SectionHeader: View {
    let label: String
    let color: Color
    var body: some View {
        HStack(spacing: 6) {
            Rectangle().fill(color).frame(width: 8, height: 1)
            Text(label)
                .font(.tech(size: 9, weight: .bold))
                .tracking(1.8)
                .foregroundStyle(color)
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.bgPanel.opacity(0.9))
    }
}

private struct FileHeader: View {
    let file: FileChange
    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(file.status.tint.color)
                .frame(width: 6, height: 6)
                .shadow(color: file.status.tint.color, radius: 4)
            Text(file.path)
                .font(.tech(size: 12, weight: .semibold))
                .foregroundStyle(.textPrimary)
            Spacer()
            Text(file.status.rawValue.uppercased())
                .font(.tech(size: 9, weight: .bold))
                .tracking(1.5)
                .foregroundStyle(file.status.tint.color)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(
                    Capsule()
                        .stroke(file.status.tint.color.opacity(0.4), lineWidth: 1)
                )
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
    }
}

private struct EmptyState: View {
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

private struct UntrackedHint: View {
    let path: String
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "questionmark.folder")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(.cyberCyan)
                .shadow(color: .cyberCyan.opacity(0.5), radius: 10)
            Text("UNTRACKED")
                .font(.tech(size: 11, weight: .bold))
                .tracking(2.0)
                .foregroundStyle(.cyberCyan)
            Text(path)
                .font(.tech(size: 11, weight: .medium))
                .foregroundStyle(.textPrimary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Text("该文件尚未被 git 跟踪，需要 git add 之后才有 diff 可看")
                .font(.tech(size: 10))
                .foregroundStyle(.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct CleanWorkingTreeView: View {
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "checkmark.shield.fill")
                .font(.system(size: 42, weight: .light))
                .foregroundStyle(.cyberGreen)
                .shadow(color: .cyberGreen.opacity(0.6), radius: 18)
            Text("WORKING TREE CLEAN")
                .font(.display(size: 16, weight: .bold))
                .tracking(3.0)
                .foregroundStyle(.cyberGreen)
            Text("没有任何未提交的变更")
                .font(.tech(size: 11))
                .foregroundStyle(.textDim)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
