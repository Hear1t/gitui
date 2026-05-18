import SwiftUI

struct RepoListPopover: View {
    @Environment(AppState.self) private var app
    @State private var search = ""

    private var filtered: [ScannedRepo] {
        if search.isEmpty { return app.scannedRepos }
        let q = search.lowercased()
        return app.scannedRepos.filter {
            $0.name.lowercased().contains(q) || $0.path.lowercased().contains(q)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.textDim)
                TextField("搜索项目...", text: $search)
                    .textFieldStyle(.plain)
                    .font(.tech(size: 12))
                if app.isScanning {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .scaleEffect(0.6)
                        .tint(.cyberGreen)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            Divider().overlay(.borderDim)

            if app.isScanning && app.scannedRepos.isEmpty {
                VStack(spacing: 8) {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(.cyberGreen)
                    Text("正在扫描本地 git 项目...")
                        .font(.tech(size: 10, weight: .semibold))
                        .tracking(1.5)
                        .foregroundStyle(.textDim)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
            } else if filtered.isEmpty {
                Text("没有找到 git 项目")
                    .font(.tech(size: 11))
                    .foregroundStyle(.textDim)
                    .padding(.vertical, 24)
                    .frame(maxWidth: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 1) {
                        ForEach(filtered) { repo in
                            RepoRow(repo: repo)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            Divider().overlay(.borderDim)

            HStack {
                Text("\(app.scannedRepos.count) 个项目")
                    .font(.tech(size: 9, weight: .medium))
                    .foregroundStyle(.textDim)
                Spacer()
                Button("关闭") { app.showRepoList = false }
                    .buttonStyle(.plain)
                    .font(.tech(size: 10, weight: .semibold))
                    .foregroundStyle(.cyberCyan)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
        .frame(width: 420, height: 380)
        .background(.bgPanel)
    }
}

private struct RepoRow: View {
    @Environment(AppState.self) private var app
    let repo: ScannedRepo
    @State private var hover = false

    var isActive: Bool { app.repoPath == repo.path && app.isLoaded }

    var body: some View {
        Button {
            app.selectScannedRepo(repo)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "folder.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(isActive ? .cyberGreen : .cyberCyan.opacity(0.7))
                VStack(alignment: .leading, spacing: 1) {
                    Text(repo.name)
                        .font(.system(size: 12, weight: isActive ? .bold : .medium))
                        .foregroundStyle(isActive ? .cyberGreen : .textPrimary)
                    Text(repo.path)
                        .font(.tech(size: 9))
                        .foregroundStyle(.textDim)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                Spacer()
                if isActive {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.cyberGreen)
                        .font(.system(size: 12))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isActive ? .cyberGreen.opacity(0.08) : (hover ? .white.opacity(0.04) : .clear))
            )
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
    }
}
