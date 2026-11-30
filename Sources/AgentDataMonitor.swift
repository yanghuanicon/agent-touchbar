import Foundation

/// 极致轻量级数据采集器：
/// - 使用 libproc 原生内存查进程（0 子进程）
/// - 对 JSON 状态/额度文件与 Codex 会话文件按 mtime 缓存（零重复读盘）
/// - 仅在快照真正变化时回调主线程更新 UI
final class AgentDataMonitor {
    var onUpdate: (([AgentKind: AgentStatusSnapshot]) -> Void)?
    var demoMode: Bool = false {
        didSet {
            demoTick = 0
            lastDispatched = nil
            refreshNow()
        }
    }

    private let queue = DispatchQueue(label: "com.agenttouchbar.monitor", qos: .utility)
    private var timer: DispatchSourceTimer?
    private var demoTick: Int = 0
    private let homeDir = FileManager.default.homeDirectoryForCurrentUser

    // 文件 mtime 缓存（文件未变更时直接复用内存字典）
    private var jsonCache: [String: (mtime: TimeInterval, value: [String: Any])] = [:]

    // Codex 会话扫描与额度缓存
    private var lastCodexDirScanAt: TimeInterval = 0
    private var cachedCodexSessionURL: URL?
    private var cachedCodexRateLimitsMtime: TimeInterval = 0
    private var cachedCodexRateLimits: [String: Any]?

    // 上次推送给 UI 的快照，用于去重避免无意义刷新
    private var lastDispatched: [AgentKind: AgentStatusSnapshot]?

    private lazy var timeFormatterShort: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    private lazy var timeFormatterLong: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MM-dd HH:mm"
        return f
    }()

    private lazy var isoFormatterFrac: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private lazy var isoFormatterPlain: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    func start() {
        stop()
        let t = DispatchSource.makeTimerSource(queue: queue)
        t.schedule(deadline: .now(), repeating: 2.0, leeway: .milliseconds(300))
        t.setEventHandler { [weak self] in
            self?.pollOnce(forceEmit: false)
        }
        timer = t
        t.resume()
    }

    func stop() {
        timer?.cancel()
        timer = nil
    }

    func refreshNow() {
        queue.async { [weak self] in
            self?.lastCodexDirScanAt = 0
            self?.pollOnce(forceEmit: true)
        }
    }

    private func pollOnce(forceEmit: Bool) {
        var snapshots: [AgentKind: AgentStatusSnapshot]
        if demoMode {
            demoTick += 1
            snapshots = makeDemoSnapshots(tick: demoTick)
        } else {
            var cClaude: Int32 = 0
            var cAgy: Int32 = 0
            var cAgyApp: Int32 = 0
            var cCodex: Int32 = 0
            ATBCountAgentProcesses(&cClaude, &cAgy, &cAgyApp, &cCodex)

            snapshots = [
                .claude: collectClaude(count: Int(cClaude)),
                .agy: collectAGY(cliCount: Int(cAgy), appCount: Int(cAgyApp)),
                .codex: collectCodex(count: Int(cCodex)),
            ]
            applyOverrideIfPresent(&snapshots)
        }

        if !forceEmit, let prev = lastDispatched, prev == snapshots {
            return
        }
        lastDispatched = snapshots

        DispatchQueue.main.async { [weak self] in
            self?.onUpdate?(snapshots)
        }
    }

    private func applyOverrideIfPresent(_ snapshots: inout [AgentKind: AgentStatusSnapshot]) {
        let overrideFile = homeDir.appendingPathComponent(".agent-touchbar/override.json")
        guard let root = readCachedJSON(at: overrideFile) else { return }

        for kind in AgentKind.allCases {
            guard let cfg = root[kind.rawValue] as? [String: Any],
                  var snap = snapshots[kind] else { continue }
            if let stStr = cfg["state"] as? String,
               let st = AgentActivityState(rawValue: stStr) {
                snap.state = st
            }
            if let pct = cfg["primaryRemainingPercent"] as? Double {
                snap.primaryRemainingPercent = max(0, min(100, pct))
            }
            if let txt = cfg["primaryQuotaText"] as? String {
                snap.primaryQuotaText = txt
            }
            snapshots[kind] = snap
        }
    }

    // MARK: - Demo 模式

    private func makeDemoSnapshots(tick: Int) -> [AgentKind: AgentStatusSnapshot] {
        let phase = (tick / 3) % 3
        let claudeState: AgentActivityState = phase == 0 ? .working : (phase == 1 ? .waiting : .idle)
        let agyState: AgentActivityState = phase == 1 ? .working : (phase == 2 ? .waiting : .working)
        let codexState: AgentActivityState = phase == 2 ? .working : (phase == 0 ? .idle : .working)

        return [
            .claude: AgentStatusSnapshot(
                kind: .claude,
                state: claudeState,
                primaryRemainingPercent: 78,
                primaryQuotaText: "5h 78%",
                detailSubtitle: "7d 86% · 演示模式",
                modelOrTool: "Claude Opus",
                processCount: 2,
                resetsAt: Date().timeIntervalSince1970 + 7200
            ),
            .agy: AgentStatusSnapshot(
                kind: .agy,
                state: agyState,
                primaryRemainingPercent: 96,
                primaryQuotaText: "5h 96%",
                detailSubtitle: "Gemini 4 · 7d 98% · 演示模式",
                modelOrTool: "Gemini 4",
                processCount: 3,
                resetsAt: nil
            ),
            .codex: AgentStatusSnapshot(
                kind: .codex,
                state: codexState,
                primaryRemainingPercent: 94,
                primaryQuotaText: "7d 94%",
                detailSubtitle: "7d 剩余 94% · 演示模式",
                modelOrTool: "Codex",
                processCount: 1,
                resetsAt: Date().timeIntervalSince1970 + 18000
            ),
        ]
    }

    // MARK: - 1. Claude Code 采集

    private func collectClaude(count: Int) -> AgentStatusSnapshot {
        let stateFile = homeDir.appendingPathComponent(".agent-touchbar/claude-state.json")
        let quotaFile = homeDir.appendingPathComponent(".agent-touchbar/claude-quota.json")

        var activity: AgentActivityState = count > 0 ? .idle : .offline
        var toolName = ""

        if count > 0 {
            if let dict = readCachedJSON(at: stateFile),
               let updated = dict["updated_at"] as? Double,
               Date().timeIntervalSince1970 - updated < 300,
               let stStr = dict["state"] as? String,
               let parsed = AgentActivityState(rawValue: stStr) {
                activity = parsed
                toolName = (dict["tool"] as? String) ?? ""
            } else if hasRecentModification(in: homeDir.appendingPathComponent(".claude/projects"), withinSeconds: 15) {
                activity = .working
            }
        }

        var remaining5h: Double? = nil
        var primaryText = count > 0 ? "就绪 · \(count)会话" : "未启动"
        var detailParts: [String] = []
        var modelName = ""
        var resetsAt: TimeInterval? = nil

        if let q = readCachedJSON(at: quotaFile) {
            if let model = q["model"] as? [String: Any],
               let display = model["display_name"] as? String {
                modelName = display
            }
            if let rl = q["rate_limits"] as? [String: Any] {
                if let five = rl["five_hour"] as? [String: Any],
                   let used = five["used_percentage"] as? Double {
                    let rem = max(0, min(100, 100.0 - used))
                    remaining5h = rem
                    primaryText = String(format: "5h %.0f%%", rem)
                    if let rAt = five["resets_at"] as? Double {
                        resetsAt = rAt
                        detailParts.append("重置 \(formatResetTime(rAt))")
                    }
                }
                if let seven = rl["seven_day"] as? [String: Any],
                   let used7 = seven["used_percentage"] as? Double {
                    let rem7 = max(0, min(100, 100.0 - used7))
                    detailParts.insert(String(format: "7d %.0f%%", rem7), at: 0)
                }
            }
        }

        if !modelName.isEmpty {
            detailParts.insert(modelName, at: 0)
        }
        if !toolName.isEmpty && activity == .working {
            detailParts.append("工具: \(toolName)")
        }
        if detailParts.isEmpty {
            detailParts.append(count > 0 ? "活跃进程 \(count) 个（发消息后自动同步额度）" : "未运行 Claude Code")
        }

        return AgentStatusSnapshot(
            kind: .claude,
            state: activity,
            primaryRemainingPercent: remaining5h,
            primaryQuotaText: primaryText,
            detailSubtitle: detailParts.joined(separator: " · "),
            modelOrTool: toolName.isEmpty ? modelName : toolName,
            processCount: count,
            resetsAt: resetsAt
        )
    }

    // MARK: - 2. Antigravity (AGY) 采集

    private func collectAGY(cliCount: Int, appCount: Int) -> AgentStatusSnapshot {
        let totalCount = cliCount + appCount
        let stateFile = homeDir.appendingPathComponent(".agent-touchbar/agy-state.json")
        let quotaFile = homeDir.appendingPathComponent(".agent-touchbar/agy-quota.json")

        var activity: AgentActivityState = totalCount > 0 ? .idle : .offline
        var toolName = ""
        var hookModelName = ""

        if totalCount > 0 {
            if let dict = readCachedJSON(at: stateFile),
               let updated = dict["updated_at"] as? Double,
               Date().timeIntervalSince1970 - updated < 300,
               let stStr = dict["state"] as? String,
               let parsed = AgentActivityState(rawValue: stStr) {
                activity = parsed
                toolName = (dict["tool"] as? String) ?? ""
                hookModelName = (dict["model"] as? String) ?? ""
            } else {
                let brainDir = homeDir.appendingPathComponent(".gemini/antigravity-cli/brain")
                let convDir = homeDir.appendingPathComponent(".gemini/antigravity-cli/conversations")
                if hasRecentModification(in: brainDir, withinSeconds: 15) ||
                   hasRecentModification(in: convDir, withinSeconds: 15) {
                    activity = .working
                }
            }
        }

        var remaining5h: Double? = nil
        var resetsAt: TimeInterval? = nil
        var quotaModelName = ""
        var detailParts: [String] = []

        if let q = readCachedJSON(at: quotaFile) {
            if let model = q["model"] as? [String: Any] {
                quotaModelName = (model["display_name"] as? String) ?? (model["id"] as? String) ?? ""
            }
            if let quota = q["quota"] as? [String: Any] {
                let isGemini = quotaModelName.isEmpty || quotaModelName.lowercased().contains("gemini")
                let keys5h = isGemini ? ["gemini-5h", "3p-5h"] : ["3p-5h", "gemini-5h"]
                let keys7d = isGemini ? ["gemini-weekly", "3p-weekly"] : ["3p-weekly", "gemini-weekly"]

                if let b5 = pickAGYBucket(quota: quota, keys: keys5h),
                   let remFrac = b5["remaining_fraction"] as? Double {
                    let pct = remFrac <= 1.0 ? remFrac * 100.0 : remFrac
                    remaining5h = max(0, min(100, pct))
                    if let ts = parseAGYResetTimestamp(bucket: b5) {
                        resetsAt = ts
                        detailParts.append("重置 \(formatResetTime(ts))")
                    }
                }
                if let b7 = pickAGYBucket(quota: quota, keys: keys7d),
                   let remFrac7 = b7["remaining_fraction"] as? Double {
                    let pct7 = remFrac7 <= 1.0 ? remFrac7 * 100.0 : remFrac7
                    detailParts.insert(String(format: "7d %.0f%%", max(0, min(100, pct7))), at: 0)
                }
            }
        }

        let rawModel = !quotaModelName.isEmpty ? quotaModelName : (!hookModelName.isEmpty ? hookModelName : detectAGYModel())
        let modelName = prettifyModelName(rawModel)

        let primaryText: String
        if let rem5 = remaining5h {
            primaryText = String(format: "5h %.0f%%", rem5)
        } else if totalCount == 0 {
            primaryText = "未启动"
        } else if !toolName.isEmpty && activity == .working {
            primaryText = shortToolLabel(toolName)
        } else if cliCount > 0 {
            primaryText = "\(modelName) · \(cliCount)会话"
        } else {
            primaryText = "\(modelName) · App"
        }

        if !rawModel.isEmpty { detailParts.insert(rawModel, at: 0) }
        if !toolName.isEmpty && activity == .working { detailParts.append("工具: \(toolName)") }
        if cliCount > 0 { detailParts.append("CLI \(cliCount)") }
        if appCount > 0 { detailParts.append("桌面端已开") }
        if detailParts.isEmpty { detailParts.append("未运行 Antigravity") }

        return AgentStatusSnapshot(
            kind: .agy,
            state: activity,
            primaryRemainingPercent: remaining5h,
            primaryQuotaText: primaryText,
            detailSubtitle: detailParts.joined(separator: " · "),
            modelOrTool: toolName.isEmpty ? modelName : toolName,
            processCount: totalCount,
            resetsAt: resetsAt
        )
    }

    private func pickAGYBucket(quota: [String: Any], keys: [String]) -> [String: Any]? {
        for key in keys {
            if let bucket = quota[key] as? [String: Any], bucket["remaining_fraction"] != nil {
                return bucket
            }
        }
        return nil
    }

    private func parseAGYResetTimestamp(bucket: [String: Any]) -> TimeInterval? {
        if let resetStr = bucket["reset_time"] as? String, !resetStr.isEmpty {
            if let d = isoFormatterFrac.date(from: resetStr) {
                return d.timeIntervalSince1970
            }
            if let d = isoFormatterPlain.date(from: resetStr) {
                return d.timeIntervalSince1970
            }
        }
        if let secs = bucket["reset_in_seconds"] as? Double, secs > 0 {
            return Date().timeIntervalSince1970 + secs
        }
        return nil
    }

    private func detectAGYModel() -> String {
        let settingsFile = homeDir.appendingPathComponent(".gemini/antigravity-cli/settings.json")
        if let dict = readCachedJSON(at: settingsFile),
           let m = dict["model"] as? String, !m.isEmpty {
            return prettifyModelName(m)
        }
        return "Gemini 4"
    }

    private func prettifyModelName(_ raw: String) -> String {
        let low = raw.lowercased()
        if low == "auto" { return "Auto" }
        if low.contains("gemini-4") || low.contains("gemini 4") { return "Gemini 4" }
        if low.contains("gemini-3") || low.contains("gemini 3") { return "Gemini 3" }
        if low.contains("opus") { return "Opus" }
        if low.contains("sonnet") { return "Sonnet" }
        return String(raw.prefix(12))
    }

    private func shortToolLabel(_ tool: String) -> String {
        switch tool {
        case "run_command": return "执行命令中"
        case "write_file", "edit_file": return "写代码中"
        case "read_file": return "读文件中"
        case "search_web": return "联网搜索中"
        default: return String(tool.prefix(10))
        }
    }

    // MARK: - 3. Codex 采集（带目录节流与文件 mtime 缓存）

    private func collectCodex(count: Int) -> AgentStatusSnapshot {
        var activity: AgentActivityState = count > 0 ? .idle : .offline
        var remainingPct: Double? = nil
        var primaryText = count > 0 ? "就绪 · \(count)会话" : "未启动"
        var detailParts: [String] = []
        var resetsAt: TimeInterval? = nil

        let now = Date().timeIntervalSince1970
        let scanInterval: TimeInterval = count > 0 ? 10.0 : 30.0
        if cachedCodexSessionURL == nil || (now - lastCodexDirScanAt) >= scanInterval {
            cachedCodexSessionURL = findLatestCodexSessionFile()
            lastCodexDirScanAt = now
        }

        if let latest = cachedCodexSessionURL {
            let mtime = fileModificationTimestamp(latest)
            if count > 0 && mtime > 0 && (now - mtime) < 15.0 {
                activity = .working
            }

            if mtime > 0 && mtime != cachedCodexRateLimitsMtime {
                cachedCodexRateLimits = parseLatestCodexRateLimits(from: latest)
                cachedCodexRateLimitsMtime = mtime
            }

            if let rl = cachedCodexRateLimits {
                if let primary = rl["primary"] as? [String: Any],
                   let used = primary["used_percent"] as? Double {
                    let rem = max(0, min(100, 100.0 - used))
                    remainingPct = rem
                    let winMin = (primary["window_minutes"] as? Int) ?? 0
                    let winTag = winMin >= 1440 ? "\(winMin / 1440)d" : (winMin >= 60 ? "\(winMin / 60)h" : "")
                    primaryText = winTag.isEmpty
                        ? String(format: "%.0f%%", rem)
                        : String(format: "%@ %.0f%%", winTag, rem)
                    if let rAt = primary["resets_at"] as? Double {
                        resetsAt = rAt
                        detailParts.append("重置 \(formatResetTime(rAt))")
                    }
                }
                if let sec = rl["secondary"] as? [String: Any],
                   let used2 = sec["used_percent"] as? Double {
                    let rem2 = max(0, min(100, 100.0 - used2))
                    detailParts.append(String(format: "副额度 %.0f%%", rem2))
                }
                if let plan = rl["plan_type"] as? String, !plan.isEmpty {
                    detailParts.insert("套餐: \(plan)", at: 0)
                }
            }
        }

        if detailParts.isEmpty {
            detailParts.append(count > 0 ? "运行中（\(count) 进程）" : "未运行 Codex")
        }

        return AgentStatusSnapshot(
            kind: .codex,
            state: activity,
            primaryRemainingPercent: remainingPct,
            primaryQuotaText: primaryText,
            detailSubtitle: detailParts.joined(separator: " · "),
            modelOrTool: "Codex",
            processCount: count,
            resetsAt: resetsAt
        )
    }

    private func findLatestCodexSessionFile() -> URL? {
        let sessionsRoot = homeDir.appendingPathComponent(".codex/sessions")
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(
            at: sessionsRoot,
            includingPropertiesForKeys: [.contentModificationDateKey, .isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else {
            return nil
        }

        var latestURL: URL? = nil
        var latestDate: Date = .distantPast
        for case let url as URL in enumerator {
            guard url.pathExtension == "jsonl" else { continue }
            guard let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .isRegularFileKey]),
                  values.isRegularFile == true,
                  let mdate = values.contentModificationDate else { continue }
            if mdate > latestDate {
                latestDate = mdate
                latestURL = url
            }
        }
        return latestURL
    }

    private func parseLatestCodexRateLimits(from fileURL: URL) -> [String: Any]? {
        guard let fh = try? FileHandle(forReadingFrom: fileURL) else { return nil }
        defer { try? fh.close() }
        let fileSize = (try? fh.seekToEnd()) ?? 0
        let readLen: UInt64 = min(fileSize, 131072)
        try? fh.seek(toOffset: fileSize - readLen)
        let data = fh.readDataToEndOfFile()
        let text = String(decoding: data, as: UTF8.self)

        let lines = text.split(separator: "\n", omittingEmptySubsequences: true)
        for line in lines.reversed() {
            guard line.contains("rate_limits") else { continue }
            guard let lineData = line.data(using: .utf8),
                  let obj = try? JSONSerialization.jsonObject(with: lineData) as? [String: Any],
                  let payload = obj["payload"] as? [String: Any],
                  let rl = payload["rate_limits"] as? [String: Any] else { continue }
            return rl
        }
        return nil
    }

    // MARK: - 通用 mtime 缓存工具

    private func fileModificationTimestamp(_ url: URL) -> TimeInterval {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              let mdate = attrs[.modificationDate] as? Date else {
            return 0
        }
        return mdate.timeIntervalSince1970
    }

    private func readCachedJSON(at url: URL) -> [String: Any]? {
        let key = url.path
        let mtime = fileModificationTimestamp(url)
        guard mtime > 0 else {
            jsonCache.removeValue(forKey: key)
            return nil
        }
        if let cached = jsonCache[key], cached.mtime == mtime {
            return cached.value
        }
        guard let data = try? Data(contentsOf: url),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        jsonCache[key] = (mtime, obj)
        return obj
    }

    private func hasRecentModification(in dir: URL, withinSeconds: TimeInterval) -> Bool {
        let fm = FileManager.default
        guard let items = try? fm.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else {
            return false
        }
        let now = Date()
        for url in items {
            if let vals = try? url.resourceValues(forKeys: [.contentModificationDateKey]),
               let mdate = vals.contentModificationDate,
               now.timeIntervalSince(mdate) <= withinSeconds {
                return true
            }
        }
        return false
    }

    private func formatResetTime(_ ts: TimeInterval) -> String {
        let now = Date().timeIntervalSince1970
        let diff = ts - now
        if diff <= 0 {
            return "已重置"
        }
        let date = Date(timeIntervalSince1970: ts)
        return diff < 86400 ? timeFormatterShort.string(from: date) : timeFormatterLong.string(from: date)
    }
}
