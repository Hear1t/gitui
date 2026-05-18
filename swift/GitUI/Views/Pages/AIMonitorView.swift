import SwiftUI

struct AIMonitorView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerRow
                toolCardsRow
                summaryCard
            }
            .padding(24)
        }
        .background(.bgVoid)
        .task { await app.loadAIStats() }
    }

    // MARK: - 顶部标题行

    private var headerRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "cpu")
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(.cyberCyan)
                .shadow(color: .cyberCyan.opacity(0.5), radius: 8)

            VStack(alignment: .leading, spacing: 2) {
                Text("AI TOKEN MONITOR")
                    .font(.display(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                Text("实时扫描本地 Claude Code / Codex / Kimi Code 日志")
                    .font(.tech(size: 10.5))
                    .foregroundStyle(.textSecondary)
            }

            Spacer()

            if app.isLoadingAI {
                ProgressView()
                    .progressViewStyle(.circular)
                    .scaleEffect(0.7)
                    .tint(.cyberGreen)
            }

            Button {
                Task { await app.loadAIStats() }
            } label: {
                Label("REFRESH", systemImage: "arrow.clockwise")
                    .font(.tech(size: 10, weight: .bold))
                    .tracking(1.5)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .tint(.cyberCyan)
        }
    }

    // MARK: - 三列工具卡

    private var toolCardsRow: some View {
        HStack(spacing: 16) {
            if app.aiStats.isEmpty && !app.isLoadingAI {
                emptyState
            } else {
                ForEach(app.aiStats) { stat in
                    ToolDetailCard(stat: stat)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 32, weight: .light))
                .foregroundStyle(.textDim)
            Text("未检测到 AI 工具日志")
                .font(.tech(size: 12))
                .foregroundStyle(.textSecondary)
            Text("确保 ~/.claude、~/.codex、~/.kimi 目录存在")
                .font(.tech(size: 10))
                .foregroundStyle(.textDim)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    // MARK: - 汇总卡片

    private var summaryCard: some View {
        let totalIn = app.aiStats.reduce(Int64(0)) { $0 + $1.inputTokens }
        let totalOut = app.aiStats.reduce(Int64(0)) { $0 + $1.outputTokens }
        let totalCache = app.aiStats.reduce(Int64(0)) { $0 + $1.cacheTokens }
        let totalSessions = app.aiStats.reduce(0) { $0 + $1.sessionCount }
        let totalAll = totalIn + totalOut + totalCache

        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 7) {
                Image(systemName: "chart.bar.xaxis")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.cyberCyan.opacity(0.7))
                Text("AGGREGATE SUMMARY")
                    .font(.tech(size: 10.5, weight: .bold))
                    .tracking(2.2)
                    .foregroundStyle(.textSecondary)
            }

            HStack(spacing: 16) {
                SummaryMetric(title: "TOTAL TOKENS", value: totalAll.tokenFormatted, accent: .cyberGreen, icon: "sum")
                SummaryMetric(title: "INPUT", value: totalIn.tokenFormatted, accent: .cyberGreen, icon: "arrow.down.circle")
                SummaryMetric(title: "OUTPUT", value: totalOut.tokenFormatted, accent: .cyberCyan, icon: "arrow.up.circle")
                SummaryMetric(title: "CACHE", value: totalCache.tokenFormatted, accent: .cyberYellow, icon: "archivebox")
                SummaryMetric(title: "SESSIONS", value: "\(totalSessions)", accent: .white, icon: "bubble.left.and.bubble.right")
            }

            if !app.aiStats.isEmpty {
                Divider().overlay(.borderDim)

                HStack(spacing: 24) {
                    ForEach(app.aiStats) { stat in
                        let toolTotal = stat.inputTokens + stat.outputTokens + stat.cacheTokens
                        let pct = totalAll > 0 ? Double(toolTotal) / Double(totalAll) * 100 : 0
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Color(hex: stat.brandColor) ?? .cyberCyan)
                                .frame(width: 6, height: 6)
                            Text(stat.tool)
                                .font(.tech(size: 10, weight: .semibold))
                                .foregroundStyle(.textPrimary)
                            Text(String(format: "%.1f%%", pct))
                                .font(.tech(size: 10, weight: .bold))
                                .foregroundStyle(Color(hex: stat.brandColor) ?? .cyberCyan)
                        }
                    }
                    Spacer()
                }

                GeometryReader { geo in
                    HStack(spacing: 2) {
                        ForEach(app.aiStats) { stat in
                            let toolTotal = stat.inputTokens + stat.outputTokens + stat.cacheTokens
                            let ratio = totalAll > 0 ? CGFloat(toolTotal) / CGFloat(totalAll) : 0
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color(hex: stat.brandColor) ?? .cyberCyan)
                                .frame(width: max(4, geo.size.width * ratio))
                                .shadow(color: (Color(hex: stat.brandColor) ?? .cyberCyan).opacity(0.4), radius: 3)
                        }
                    }
                }
                .frame(height: 10)
                .clipShape(RoundedRectangle(cornerRadius: 5))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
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

// MARK: - 工具详情大卡

private struct ToolDetailCard: View {
    let stat: AIToolStats

    var brandColor: Color {
        Color(hex: stat.brandColor) ?? .cyberCyan
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(stat.logoAsset)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 36, height: 36)
                    .clipShape(Circle())
                    .shadow(color: brandColor.opacity(0.6), radius: 6)

                VStack(alignment: .leading, spacing: 2) {
                    Text(stat.tool)
                        .font(.display(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                    Text(stat.model)
                        .font(.tech(size: 10, weight: .semibold))
                        .foregroundStyle(brandColor)
                        .lineLimit(1)
                }

                Spacer()

                Text("\(stat.sessionCount)")
                    .font(.display(size: 22, weight: .bold))
                    .foregroundStyle(brandColor)
                    .shadow(color: brandColor.opacity(0.4), radius: 6)
                Text("sessions")
                    .font(.tech(size: 9, weight: .semibold))
                    .foregroundStyle(.textSecondary)
            }

            Divider().overlay(brandColor.opacity(0.25))

            HStack(spacing: 16) {
                DetailTokenBlock(label: "INPUT", value: stat.inputTokens, color: .cyberGreen)
                DetailTokenBlock(label: "OUTPUT", value: stat.outputTokens, color: .cyberCyan)
                DetailTokenBlock(label: "CACHE", value: stat.cacheTokens, color: .cyberYellow)
            }

            Spacer(minLength: 0)

            if let last = stat.lastActive {
                HStack(spacing: 5) {
                    Circle()
                        .fill(brandColor)
                        .frame(width: 5, height: 5)
                        .shadow(color: brandColor, radius: 4)
                    Text("最后活跃: \(DashboardView.relativeTime(last))")
                        .font(.tech(size: 9.5))
                        .foregroundStyle(.textSecondary)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(brandColor.opacity(0.04))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(brandColor.opacity(0.22), lineWidth: 1)
                )
        )
    }
}

private struct DetailTokenBlock: View {
    let label: String
    let value: Int64
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.tech(size: 9, weight: .bold))
                .tracking(1.5)
                .foregroundStyle(.textSecondary)
            Text(value.tokenFormatted)
                .font(.display(size: 20, weight: .bold))
                .foregroundStyle(color)
                .shadow(color: color.opacity(0.4), radius: 6)
        }
    }
}

private struct SummaryMetric: View {
    let title: String
    let value: String
    let accent: Color
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 9))
                    .foregroundStyle(accent.opacity(0.7))
                Text(title)
                    .font(.tech(size: 9, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(.textSecondary)
            }
            Text(value)
                .font(.display(size: 26, weight: .bold))
                .foregroundStyle(accent)
                .shadow(color: accent.opacity(0.4), radius: 8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(accent.opacity(0.04))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(accent.opacity(0.15), lineWidth: 1)
                )
        )
    }
}
