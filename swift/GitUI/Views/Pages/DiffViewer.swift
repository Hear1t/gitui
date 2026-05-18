import SwiftUI

private let maxDiffLines = 3000

struct DiffViewer: View {
    let diff: String

    var body: some View {
        let lines = Self.parseLines(diff)
        ScrollView([.vertical, .horizontal]) {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(0..<lines.count, id: \.self) { i in
                    DiffLineRow(line: lines[i])
                }
                if diff.split(separator: "\n", omittingEmptySubsequences: false).count > maxDiffLines {
                    HStack(spacing: 6) {
                        Image(systemName: "ellipsis.circle")
                            .font(.system(size: 12))
                        Text("DIFF 过大，仅显示前 \(maxDiffLines) 行")
                            .font(.tech(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(.cyberYellow)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                }
            }
            .padding(.vertical, 6)
        }
        .background(.bgVoid)
    }

    private static func parseLines(_ raw: String) -> [DiffLine] {
        let splits = raw.split(separator: "\n", maxSplits: maxDiffLines, omittingEmptySubsequences: false)
        return splits.prefix(maxDiffLines).map(DiffLine.init)
    }
}

private struct DiffLine {
    enum Kind { case header, fileMeta, hunk, addition, deletion, context }

    let raw: String
    let kind: Kind

    init(_ raw: any StringProtocol) {
        self.raw = String(raw)
        let s = self.raw
        if s.hasPrefix("diff --git") || s.hasPrefix("index ") {
            self.kind = .header
        } else if s.hasPrefix("+++") || s.hasPrefix("---") {
            self.kind = .fileMeta
        } else if s.hasPrefix("@@") {
            self.kind = .hunk
        } else if s.hasPrefix("+") {
            self.kind = .addition
        } else if s.hasPrefix("-") {
            self.kind = .deletion
        } else {
            self.kind = .context
        }
    }
}

private struct DiffLineRow: View {
    let line: DiffLine

    var body: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(barColor)
                .frame(width: 3)
            Text(line.raw)
                .font(.system(size: 11.5, weight: weight, design: .monospaced))
                .foregroundStyle(textColor)
                .lineLimit(1)
                .truncationMode(.tail)
                .padding(.horizontal, 8)
                .padding(.vertical, 1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(rowBackground)
    }

    private var barColor: Color {
        switch line.kind {
        case .addition: return .cyberGreen
        case .deletion: return .cyberRed
        case .hunk:     return .cyberCyan
        case .header, .fileMeta: return .cyberYellow.opacity(0.6)
        case .context:  return .clear
        }
    }

    private var textColor: Color {
        switch line.kind {
        case .addition: return .cyberGreen
        case .deletion: return .cyberRed
        case .hunk:     return .cyberCyan
        case .header:   return .textSecondary
        case .fileMeta: return .cyberYellow
        case .context:  return .textPrimary.opacity(0.8)
        }
    }

    private var rowBackground: Color {
        switch line.kind {
        case .addition: return .cyberGreen.opacity(0.06)
        case .deletion: return .cyberRed.opacity(0.06)
        case .hunk:     return .white.opacity(0.03)
        case .header, .fileMeta: return .white.opacity(0.03)
        case .context:  return .clear
        }
    }

    private var weight: Font.Weight {
        switch line.kind {
        case .hunk, .header: return .semibold
        default: return .regular
        }
    }
}
