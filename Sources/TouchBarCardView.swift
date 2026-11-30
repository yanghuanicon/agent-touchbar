import AppKit
import Foundation

/// 单个智能体在 Touch Bar 上的精致动画卡片（极致省电按需重绘版）
/// - 左侧 58pt 专属小窝舞台：工作时平滑左右漫步，空闲时居中偶尔眨眼，无变化帧 0 次重绘
/// - 右侧 114pt 独立信息区：名称 + 状态灯 + 迷你额度进度条 + 百分比
final class TouchBarCardView: NSView {
    let kind: AgentKind
    var onTap: ((AgentKind) -> Void)?
    var onNeedHighFPS: (() -> Void)?

    private(set) var snapshot: AgentStatusSnapshot
    private var frameIndex: Int = 0
    private var tickCount: Int = 0
    private var pulsePhase: Double = 0
    private var bounceStepsRemaining: Int = 0

    // 左侧专属小窝舞台几何参数
    private let stageMinX: CGFloat = 4.0
    private let stageWidth: CGFloat = 58.0
    private let spriteSize: CGFloat = 24.0
    private var minWalkX: CGFloat { stageMinX + 1.0 }
    private var maxWalkX: CGFloat { stageMinX + stageWidth - spriteSize - 1.0 }
    private var centerHomeX: CGFloat { stageMinX + (stageWidth - spriteSize) / 2.0 }

    private var walkX: CGFloat = 21.0
    private var walkDir: CGFloat = 1.0
    private var turnPauseTicks: Int = 0

    // 复用字体实例，避免每帧重复构造
    private static let nameFont = NSFont.systemFont(ofSize: 10.0, weight: .bold)
    private static let stateFont = NSFont.systemFont(ofSize: 9.0, weight: .medium)
    private static let quotaFont = NSFont.monospacedDigitSystemFont(ofSize: 9.0, weight: .semibold)

    /// 是否需要高帧率（10 FPS）驱动：工作中、待确认、点击跳动中、或尚未平滑归位
    var needsHighFPS: Bool {
        snapshot.state == .working ||
        snapshot.state == .waiting ||
        bounceStepsRemaining > 0 ||
        abs(walkX - centerHomeX) > 0.5
    }

    var needsLowFPS: Bool {
        snapshot.state == .idle
    }

    init(kind: AgentKind, width: CGFloat = 186) {
        self.kind = kind
        self.snapshot = AgentStatusSnapshot.placeholder(for: kind)
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: 30))
        self.walkX = centerHomeX
        wantsLayer = true
        let click = NSClickGestureRecognizer(target: self, action: #selector(handleClick))
        addGestureRecognizer(click)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var intrinsicContentSize: NSSize {
        NSSize(width: frame.width, height: 30)
    }

    func update(snapshot: AgentStatusSnapshot) {
        guard self.snapshot != snapshot else { return }
        self.snapshot = snapshot
        needsDisplay = true
    }

    /// 按当前调度器步长推进动画，仅在视觉画面确实变化时标记 needsDisplay
    func advanceAnimation(isHighFPS: Bool) {
        tickCount += 1
        var dirty = false

        switch snapshot.state {
        case .working:
            pulsePhase += 0.16
            dirty = true
            if tickCount % 3 == 0 {
                frameIndex += 1
            }
            if turnPauseTicks > 0 {
                turnPauseTicks -= 1
            } else {
                walkX += walkDir * 1.0
                if walkX >= maxWalkX {
                    walkX = maxWalkX
                    walkDir = -1.0
                    turnPauseTicks = 6
                } else if walkX <= minWalkX {
                    walkX = minWalkX
                    walkDir = 1.0
                    turnPauseTicks = 6
                }
            }
        case .waiting:
            pulsePhase += 0.22
            dirty = true
            if tickCount % 5 == 0 {
                frameIndex += 1
            }
            if returnToCenterStep() { dirty = true }
        case .idle:
            // 高帧率下每 10 tick 推进一次（~1 Hz），低帧率下每 tick 推进一次（~1 Hz）
            let stepDiv = isHighFPS ? 10 : 1
            if tickCount % stepDiv == 0 {
                let prev = frameIndex
                frameIndex += 1
                if prev != frameIndex {
                    dirty = true
                }
            }
            if returnToCenterStep() { dirty = true }
        case .offline:
            if frameIndex != 0 {
                frameIndex = 0
                dirty = true
            }
            if returnToCenterStep() { dirty = true }
        }

        if bounceStepsRemaining > 0 {
            bounceStepsRemaining -= 1
            dirty = true
        }

        if dirty {
            needsDisplay = true
        }
    }

    private func returnToCenterStep() -> Bool {
        turnPauseTicks = 0
        if abs(walkX - centerHomeX) > 0.5 {
            walkDir = walkX > centerHomeX ? -1.0 : 1.0
            walkX += (centerHomeX - walkX) * 0.28
            return true
        }
        if walkX != centerHomeX || walkDir != 1.0 {
            walkX = centerHomeX
            walkDir = 1.0
            return true
        }
        return false
    }

    @objc private func handleClick() {
        bounceStepsRemaining = 5
        needsDisplay = true
        onNeedHighFPS?()
        onTap?(kind)
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.saveGState()
        defer { ctx.restoreGState() }

        let cardRect = bounds.insetBy(dx: 0.5, dy: 1.0)
        let bgPath = NSBezierPath(roundedRect: cardRect, xRadius: 7, yRadius: 7)

        let bgColor: NSColor
        switch snapshot.state {
        case .working:
            bgColor = kind.accentColor.blended(withFraction: 0.86, of: NSColor(calibratedWhite: 0.08, alpha: 1)) ?? NSColor(calibratedWhite: 0.12, alpha: 1)
        case .waiting:
            bgColor = NSColor(calibratedRed: 0.24, green: 0.18, blue: 0.05, alpha: 1.0)
        case .idle:
            bgColor = NSColor(calibratedWhite: 0.12, alpha: 1.0)
        case .offline:
            bgColor = NSColor(calibratedWhite: 0.09, alpha: 1.0)
        }
        bgColor.setFill()
        bgPath.fill()

        let pulse = 0.5 + 0.5 * sin(pulsePhase)
        let borderColor: NSColor
        switch snapshot.state {
        case .working:
            borderColor = kind.accentColor.withAlphaComponent(CGFloat(0.45 + 0.50 * pulse))
        case .waiting:
            borderColor = NSColor(calibratedRed: 0.99, green: 0.77, blue: 0.16, alpha: CGFloat(0.55 + 0.45 * pulse))
        case .idle:
            borderColor = NSColor(calibratedWhite: 0.28, alpha: 0.75)
        case .offline:
            borderColor = NSColor(calibratedWhite: 0.20, alpha: 0.55)
        }
        borderColor.setStroke()
        bgPath.lineWidth = snapshot.state == .working || snapshot.state == .waiting ? 1.2 : 0.8
        bgPath.stroke()

        // 1. 左侧专属小窝舞台
        let stageRect = NSRect(x: stageMinX, y: 3.0, width: stageWidth, height: 24.0)
        NSColor(calibratedWhite: 0.04, alpha: 0.62).setFill()
        NSBezierPath(roundedRect: stageRect, xRadius: 5, yRadius: 5).fill()

        let bounceY: CGFloat
        if bounceStepsRemaining > 0 {
            let t = Double(bounceStepsRemaining) / 5.0
            bounceY = CGFloat(sin(t * .pi) * 3.0)
        } else {
            bounceY = 0
        }
        let spriteRect = NSRect(x: walkX, y: 3.0, width: spriteSize, height: spriteSize)
        PixelSprites.draw(
            kind: kind,
            state: snapshot.state,
            frameIndex: frameIndex,
            in: spriteRect,
            bounceOffsetY: bounceY,
            flippedHorizontally: walkDir < 0
        )

        // 2. 右侧第一行：名称 + 状态呼吸点 + 短状态文字
        let textX: CGFloat = stageMinX + stageWidth + 5.0
        let nameAttrs: [NSAttributedString.Key: Any] = [
            .font: Self.nameFont,
            .foregroundColor: snapshot.state == .offline
                ? NSColor(calibratedWhite: 0.58, alpha: 1.0)
                : NSColor.white,
        ]
        NSAttributedString(string: kind.displayName, attributes: nameAttrs)
            .draw(at: NSPoint(x: textX, y: 15.0))

        let stateAttrs: [NSAttributedString.Key: Any] = [
            .font: Self.stateFont,
            .foregroundColor: snapshot.state.indicatorColor,
        ]
        let stateStr = NSAttributedString(string: snapshot.state.shortLabel, attributes: stateAttrs)
        let stateSize = stateStr.size()
        let stateX = bounds.width - stateSize.width - 6
        stateStr.draw(at: NSPoint(x: stateX, y: 15.2))

        let dotAlpha: CGFloat = (snapshot.state == .working || snapshot.state == .waiting)
            ? CGFloat(0.45 + 0.55 * pulse)
            : 0.85
        snapshot.state.indicatorColor.withAlphaComponent(dotAlpha).setFill()
        NSBezierPath(ovalIn: NSRect(x: stateX - 7, y: 18.2, width: 4.5, height: 4.5)).fill()

        // 3. 右侧第二行：额度进度条 + 数值
        if let remPct = snapshot.primaryRemainingPercent {
            let barWidth: CGFloat = 68
            let barHeight: CGFloat = 5.0
            let barRect = NSRect(x: textX, y: 6.0, width: barWidth, height: barHeight)

            NSColor(calibratedWhite: 0.24, alpha: 0.92).setFill()
            NSBezierPath(roundedRect: barRect, xRadius: 2.5, yRadius: 2.5).fill()

            let fillRatio = CGFloat(max(0.03, min(1.0, remPct / 100.0)))
            let fillColor: NSColor
            if remPct < 20 {
                fillColor = NSColor(calibratedRed: 0.96, green: 0.30, blue: 0.30, alpha: 1.0)
            } else if remPct < 45 {
                fillColor = NSColor(calibratedRed: 0.98, green: 0.72, blue: 0.16, alpha: 1.0)
            } else {
                fillColor = kind.accentColor
            }
            fillColor.setFill()
            NSBezierPath(roundedRect: NSRect(x: barRect.minX, y: barRect.minY, width: barWidth * fillRatio, height: barHeight), xRadius: 2.5, yRadius: 2.5).fill()

            let quotaAttrs: [NSAttributedString.Key: Any] = [
                .font: Self.quotaFont,
                .foregroundColor: NSColor(calibratedWhite: 0.88, alpha: 1.0),
            ]
            NSAttributedString(string: snapshot.primaryQuotaText, attributes: quotaAttrs)
                .draw(at: NSPoint(x: barRect.maxX + 5, y: 3.0))
        } else {
            let subAttrs: [NSAttributedString.Key: Any] = [
                .font: Self.stateFont,
                .foregroundColor: snapshot.state == .offline
                    ? NSColor(calibratedWhite: 0.45, alpha: 1.0)
                    : kind.secondaryAccent.withAlphaComponent(0.95),
            ]
            NSAttributedString(string: snapshot.primaryQuotaText, attributes: subAttrs)
                .draw(at: NSPoint(x: textX, y: 3.2))
        }
    }
}
