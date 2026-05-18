import Foundation

struct AIToolStats: Identifiable {
    var id: String { tool }
    let tool: String
    let model: String
    let sessionCount: Int
    let inputTokens: Int64
    let outputTokens: Int64
    let cacheTokens: Int64
    let lastActive: Date?
    let brandColor: String

    var totalTokens: Int64 { inputTokens + outputTokens }
}

actor AITokenService {
    static let shared = AITokenService()

    private let home = NSHomeDirectory()

    func scanAll() async -> [AIToolStats] {
        async let claude = scanClaude()
        async let codex = scanCodex()
        async let kimi = scanKimi()
        return await [claude, codex, kimi]
    }

    // MARK: - Claude Code

    private func scanClaude() -> AIToolStats {
        let root = (home as NSString).appendingPathComponent(".claude/projects")
        let fm = FileManager.default

        var totalInput: Int64 = 0
        var totalOutput: Int64 = 0
        var totalCache: Int64 = 0
        var sessionCount = 0
        var models: [String: Int] = [:]
        var latestDate: Date?

        guard let projects = try? fm.contentsOfDirectory(atPath: root) else {
            return makeStats("Claude Code", model: "-", sessions: 0, input: 0, output: 0, cache: 0, last: nil, color: "#E8713A")
        }

        for project in projects {
            let projPath = (root as NSString).appendingPathComponent(project)
            guard let files = try? fm.contentsOfDirectory(atPath: projPath) else { continue }
            let jsonlFiles = files.filter { $0.hasSuffix(".jsonl") }

            for file in jsonlFiles {
                let filePath = (projPath as NSString).appendingPathComponent(file)
                guard let data = fm.contents(atPath: filePath),
                      let content = String(data: data, encoding: .utf8) else { continue }

                var sessionHasUsage = false
                for line in content.split(separator: "\n") {
                    guard line.contains("\"type\":\"assistant\"") || line.contains("\"type\": \"assistant\"") else { continue }
                    guard line.contains("usage") else { continue }

                    if let parsed = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any],
                       parsed["type"] as? String == "assistant",
                       let message = parsed["message"] as? [String: Any],
                       let usage = message["usage"] as? [String: Any] {

                        let input = (usage["input_tokens"] as? Int64) ?? Int64(usage["input_tokens"] as? Int ?? 0)
                        let output = (usage["output_tokens"] as? Int64) ?? Int64(usage["output_tokens"] as? Int ?? 0)
                        let cacheCreation = (usage["cache_creation_input_tokens"] as? Int64) ?? Int64(usage["cache_creation_input_tokens"] as? Int ?? 0)
                        let cacheRead = (usage["cache_read_input_tokens"] as? Int64) ?? Int64(usage["cache_read_input_tokens"] as? Int ?? 0)

                        totalInput += input
                        totalOutput += output
                        totalCache += cacheCreation + cacheRead
                        sessionHasUsage = true

                        if let model = message["model"] as? String {
                            models[model, default: 0] += 1
                        }
                    }
                }
                if sessionHasUsage {
                    sessionCount += 1
                    let attrs = try? fm.attributesOfItem(atPath: filePath)
                    if let mod = attrs?[.modificationDate] as? Date {
                        if latestDate == nil || mod > latestDate! { latestDate = mod }
                    }
                }
            }
        }

        let topModel = models.max(by: { $0.value < $1.value })?.key ?? "-"
        return makeStats("Claude Code", model: topModel, sessions: sessionCount,
                         input: totalInput, output: totalOutput, cache: totalCache,
                         last: latestDate, color: "#E8713A")
    }

    // MARK: - Codex

    private func scanCodex() -> AIToolStats {
        let root = (home as NSString).appendingPathComponent(".codex/sessions")
        let fm = FileManager.default

        var totalInput: Int64 = 0
        var totalOutput: Int64 = 0
        var totalCache: Int64 = 0
        var sessionCount = 0
        var models: [String: Int] = [:]
        var latestDate: Date?

        let jsonlFiles = collectJSONLFiles(at: root, maxDepth: 4)

        for filePath in jsonlFiles {
            guard let data = fm.contents(atPath: filePath),
                  let content = String(data: data, encoding: .utf8) else { continue }

            var sessionMaxInput: Int64 = 0
            var sessionMaxOutput: Int64 = 0
            var sessionMaxCache: Int64 = 0
            var sessionModel: String?
            var hasTokenData = false

            for line in content.split(separator: "\n") {
                guard let parsed = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any] else { continue }
                let tp = parsed["type"] as? String ?? ""

                if tp == "turn_context", let payload = parsed["payload"] as? [String: Any],
                   let model = payload["model"] as? String {
                    sessionModel = model
                }

                if tp == "event_msg", let payload = parsed["payload"] as? [String: Any],
                   let info = payload["info"] as? [String: Any],
                   let totalUsage = info["total_token_usage"] as? [String: Any] {

                    let input = (totalUsage["input_tokens"] as? Int64) ?? Int64(totalUsage["input_tokens"] as? Int ?? 0)
                    let output = (totalUsage["output_tokens"] as? Int64) ?? Int64(totalUsage["output_tokens"] as? Int ?? 0)
                    let cached = (totalUsage["cached_input_tokens"] as? Int64) ?? Int64(totalUsage["cached_input_tokens"] as? Int ?? 0)

                    sessionMaxInput = max(sessionMaxInput, input)
                    sessionMaxOutput = max(sessionMaxOutput, output)
                    sessionMaxCache = max(sessionMaxCache, cached)
                    hasTokenData = true
                }
            }

            if hasTokenData {
                totalInput += sessionMaxInput
                totalOutput += sessionMaxOutput
                totalCache += sessionMaxCache
                sessionCount += 1
                if let m = sessionModel { models[m, default: 0] += 1 }
                let attrs = try? fm.attributesOfItem(atPath: filePath)
                if let mod = attrs?[.modificationDate] as? Date {
                    if latestDate == nil || mod > latestDate! { latestDate = mod }
                }
            }
        }

        let topModel = models.max(by: { $0.value < $1.value })?.key ?? "-"
        return makeStats("Codex", model: topModel, sessions: sessionCount,
                         input: totalInput, output: totalOutput, cache: totalCache,
                         last: latestDate, color: "#10A37F")
    }

    // MARK: - Kimi Code

    private func scanKimi() -> AIToolStats {
        let root = (home as NSString).appendingPathComponent(".kimi/sessions")
        let fm = FileManager.default

        var totalInput: Int64 = 0
        var totalOutput: Int64 = 0
        var sessionCount = 0
        var latestDate: Date?

        let modelName = readKimiModelName() ?? "Kimi-k2.6"

        let wireFiles = collectFiles(named: "wire.jsonl", at: root, maxDepth: 5)

        for filePath in wireFiles {
            guard let data = fm.contents(atPath: filePath),
                  let content = String(data: data, encoding: .utf8) else { continue }

            var sessionInput: Int64 = 0
            var sessionOutput: Int64 = 0
            var hasData = false

            for line in content.split(separator: "\n") {
                guard let parsed = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any],
                      let message = parsed["message"] as? [String: Any] else { continue }

                let msgType = message["type"] as? String ?? ""

                if msgType == "AssistantMessage", let payload = message["payload"] as? [String: Any],
                   let usage = payload["usage"] as? [String: Any] {
                    let input = (usage["input_tokens"] as? Int64) ?? Int64(usage["input_tokens"] as? Int ?? 0)
                    let output = (usage["output_tokens"] as? Int64) ?? Int64(usage["output_tokens"] as? Int ?? 0)
                    sessionInput += input
                    sessionOutput += output
                    hasData = true
                }

                if msgType == "StatusUpdate", let payload = message["payload"] as? [String: Any],
                   let usage = payload["usage"] as? [String: Any] {
                    let input = (usage["input_tokens"] as? Int64) ?? Int64(usage["input_tokens"] as? Int ?? 0)
                    let output = (usage["output_tokens"] as? Int64) ?? Int64(usage["output_tokens"] as? Int ?? 0)
                    if input > 0 || output > 0 {
                        sessionInput = max(sessionInput, input)
                        sessionOutput = max(sessionOutput, output)
                        hasData = true
                    }
                }
            }

            if hasData {
                totalInput += sessionInput
                totalOutput += sessionOutput
                sessionCount += 1
                let attrs = try? fm.attributesOfItem(atPath: filePath)
                if let mod = attrs?[.modificationDate] as? Date {
                    if latestDate == nil || mod > latestDate! { latestDate = mod }
                }
            }
        }

        return makeStats("Kimi Code", model: modelName, sessions: sessionCount,
                         input: totalInput, output: totalOutput, cache: 0,
                         last: latestDate, color: "#7C5CFC")
    }

    // MARK: - Helpers

    private func readKimiModelName() -> String? {
        let configPath = (home as NSString).appendingPathComponent(".kimi/config.toml")
        guard let data = FileManager.default.contents(atPath: configPath),
              let content = String(data: data, encoding: .utf8) else { return nil }
        for line in content.split(separator: "\n") {
            if line.contains("display_name") {
                let parts = line.split(separator: "=", maxSplits: 1)
                if parts.count == 2 {
                    return parts[1].trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "'", with: "").replacingOccurrences(of: "\"", with: "")
                }
            }
        }
        return nil
    }

    private func collectJSONLFiles(at root: String, maxDepth: Int) -> [String] {
        var result: [String] = []
        collectRecursive(path: root, depth: 0, maxDepth: maxDepth, ext: ".jsonl", result: &result)
        return result
    }

    private func collectFiles(named target: String, at root: String, maxDepth: Int) -> [String] {
        var result: [String] = []
        collectNamedRecursive(path: root, target: target, depth: 0, maxDepth: maxDepth, result: &result)
        return result
    }

    private func collectRecursive(path: String, depth: Int, maxDepth: Int, ext: String, result: inout [String]) {
        guard depth <= maxDepth else { return }
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(atPath: path) else { return }
        for entry in entries {
            let full = (path as NSString).appendingPathComponent(entry)
            var isDir: ObjCBool = false
            fm.fileExists(atPath: full, isDirectory: &isDir)
            if isDir.boolValue {
                collectRecursive(path: full, depth: depth + 1, maxDepth: maxDepth, ext: ext, result: &result)
            } else if entry.hasSuffix(ext) {
                result.append(full)
            }
        }
    }

    private func collectNamedRecursive(path: String, target: String, depth: Int, maxDepth: Int, result: inout [String]) {
        guard depth <= maxDepth else { return }
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(atPath: path) else { return }
        for entry in entries {
            let full = (path as NSString).appendingPathComponent(entry)
            var isDir: ObjCBool = false
            fm.fileExists(atPath: full, isDirectory: &isDir)
            if isDir.boolValue {
                collectNamedRecursive(path: full, target: target, depth: depth + 1, maxDepth: maxDepth, result: &result)
            } else if entry == target {
                result.append(full)
            }
        }
    }

    private func makeStats(_ tool: String, model: String, sessions: Int,
                           input: Int64, output: Int64, cache: Int64,
                           last: Date?, color: String) -> AIToolStats {
        AIToolStats(tool: tool, model: model, sessionCount: sessions,
                    inputTokens: input, outputTokens: output, cacheTokens: cache,
                    lastActive: last, brandColor: color)
    }
}

// MARK: - Token 格式化

extension Int64 {
    var tokenFormatted: String {
        if self >= 1_000_000_000 {
            return String(format: "%.1fB", Double(self) / 1_000_000_000)
        } else if self >= 1_000_000 {
            return String(format: "%.1fM", Double(self) / 1_000_000)
        } else if self >= 1_000 {
            return String(format: "%.1fK", Double(self) / 1_000)
        }
        return "\(self)"
    }
}
