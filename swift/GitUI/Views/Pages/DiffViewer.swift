import SwiftUI

/// 简单的 unified diff 渲染器：按行染色，monospaced 字体
struct DiffViewer: View {
    let diff: String

    var body: some View {
        ScrollView([.vertical, .horizontal]) {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(Array(parsedLines.enumerated()), id: \.offset) { _, line in
                    DiffLineRow(line: line)
                }
            }
            .padding(.vertical, 6)
        }
        .background(.bgVoid)
    }

    private var parsedLines: [DiffLine] {
        diff.split(separator: "\n", omittingEmptySubsequences: false).map(DiffLine.init)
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
        case .addition: return .cyberGreen.opacity(0.95)
        case .deletion: return .cyberRed.opacity(0.92)
        case .hunk:     return .cyberCyan
        case .header:   return .textDim
        case .fileMeta: return .cyberYellow.opacity(0.85)
        case .context:  return .textSecondary
        }
    }

    private var rowBackground: Color {
        switch line.kind {
        case .addition: return .cyberGreen.opacity(0.05)
        case .deletion: return .cyberRed.opacity(0.05)
        case .hunk:     return .white.opacity(0.02)
        case .header, .fileMeta: return .white.opacity(0.025)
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
