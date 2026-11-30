import AppKit
import Foundation

enum AgentKind: String, CaseIterable {
    case claude
    case agy
    case codex

    var displayName: String {
        switch self {
        case .claude: return "Claude"
        case .agy: return "Antigravity"
        case .codex: return "Codex"
        }
    }

    var accentColor: NSColor {
        switch self {
        case .claude: return NSColor(calibratedRed: 0.85, green: 0.47, blue: 0.34, alpha: 1.0) // #D97757 暖橘
        case .agy: return NSColor(calibratedRed: 0.42, green: 0.47, blue: 0.98, alpha: 1.0)    // #6B78FA 紫蓝
        case .codex: return NSColor(calibratedRed: 0.08, green: 0.74, blue: 0.52, alpha: 1.0)  // #14BD85 翡翠绿
        }
    }

    var secondaryAccent: NSColor {
        switch self {
        case .claude: return NSColor(calibratedRed: 0.96, green: 0.65, blue: 0.49, alpha: 1.0)
        case .agy: return NSColor(calibratedRed: 0.22, green: 0.74, blue: 0.97, alpha: 1.0)
        case .codex: return NSColor(calibratedRed: 0.22, green: 0.85, blue: 0.62, alpha: 1.0)
        }
    }
}

enum AgentActivityState: String {
    case working  // 思考 / 调用工具中
    case waiting  // 等待权限或用户输入
    case idle     // 运行中但空闲
    case offline  // 未启动

    var shortLabel: String {
        switch self {
        case .working: return "工作中"
        case .waiting: return "待确认"
        case .idle: return "空闲"
        case .offline: return "离线"
        }
    }

    var indicatorColor: NSColor {
        switch self {
        case .working: return NSColor(calibratedRed: 0.20, green: 0.88, blue: 0.48, alpha: 1.0)
        case .waiting: return NSColor(calibratedRed: 0.98, green: 0.75, blue: 0.14, alpha: 1.0)
        case .idle: return NSColor(calibratedRed: 0.56, green: 0.60, blue: 0.68, alpha: 1.0)
        case .offline: return NSColor(calibratedRed: 0.34, green: 0.36, blue: 0.40, alpha: 1.0)
        }
    }
}

struct AgentStatusSnapshot: Equatable {
    let kind: AgentKind
    var state: AgentActivityState
    /// 主剩余额度百分比 (0...100)，若无数据则为 nil
    var primaryRemainingPercent: Double?
    /// 主额度短标签，例如 "5h 82%" / "98%"
    var primaryQuotaText: String
    /// 副额度说明（用于菜单栏详情），例如 "7d 91% · 重置 14:30"
    var detailSubtitle: String
    /// 当前模型名或工具名
    var modelOrTool: String
    /// 活跃进程数
    var processCount: Int
    /// 重置时间（Unix 时间戳，可选）
    var resetsAt: TimeInterval?

    static func placeholder(for kind: AgentKind) -> AgentStatusSnapshot {
        AgentStatusSnapshot(
            kind: kind,
            state: .offline,
            primaryRemainingPercent: nil,
            primaryQuotaText: kind == .agy ? "待机" : "暂无额度",
            detailSubtitle: "等待采集数据",
            modelOrTool: "",
            processCount: 0,
            resetsAt: nil
        )
    }
}
