import AppKit
import Foundation

/// 管理 MacBook Pro 物理 Touch Bar 的 Control Strip 图标与常驻三小人面板
/// 支持自适应帧率（工作中 10 FPS / 全空闲 1 FPS / 收起或息屏 0 FPS 休眠）
final class TouchBarManager: NSObject, NSTouchBarDelegate {
    private static let trayItemId = NSTouchBarItem.Identifier("com.agenttouchbar.tray")
    private static let panelItemId = NSTouchBarItem.Identifier("com.agenttouchbar.panel")

    private enum TimerMode: Equatable {
        case stopped
        case lowFPS   // 1 FPS（全空闲偶尔眨眼）
        case highFPS  // 10 FPS（工作中左右漫步 / 等待闪烁 / 点击跳动）
    }

    private var trayItem: NSCustomTouchBarItem?
    private var modalTouchBar: NSTouchBar?
    private var cardViews: [AgentKind: TouchBarCardView] = [:]
    private var latestSnapshots: [AgentKind: AgentStatusSnapshot] = [:]
    private var animTimer: Timer?
    private var timerMode: TimerMode = .stopped
    private var screenAsleep: Bool = false
    private(set) var isPresented: Bool = false

    var onCardTapped: ((AgentKind) -> Void)?

    func setupAndPresent() {
        guard ATBIsDFRAvailable() else {
            NSLog("[AgentTouchBar] 当前系统不支持 DFRFoundation（无物理 Touch Bar），仅运行菜单栏模式")
            return
        }

        // 监听息屏/亮屏，息屏时彻底暂停动画定时（0 FPS，既省电又不碰显示管线）
        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(self, selector: #selector(handleScreenSleep), name: NSWorkspace.screensDidSleepNotification, object: nil)
        nc.addObserver(self, selector: #selector(handleScreenWake), name: NSWorkspace.screensDidWakeNotification, object: nil)

        ATBSetSystemModalShowsCloseBox(true)

        let tray = NSCustomTouchBarItem(identifier: Self.trayItemId)
        let btn = NSButton(image: PixelSprites.makeTrayIcon(size: NSSize(width: 24, height: 18)), target: self, action: #selector(toggleTouchBar))
        btn.isBordered = false
        tray.view = btn
        trayItem = tray

        ATBAddSystemTrayItem(tray)
        ATBSetControlStripPresence(Self.trayItemId, true)

        let bar = NSTouchBar()
        bar.delegate = self
        bar.defaultItemIdentifiers = [Self.panelItemId]
        modalTouchBar = bar

        present()
    }

    func present() {
        guard let bar = modalTouchBar, ATBIsDFRAvailable() else { return }
        ATBPresentSystemModalTouchBar(bar, Self.trayItemId)
        isPresented = true
        reconcileAnimationTimer()
    }

    func dismiss() {
        guard let bar = modalTouchBar, ATBIsDFRAvailable() else { return }
        ATBDismissSystemModalTouchBar(bar)
        isPresented = false
        reconcileAnimationTimer()
    }

    @objc func toggleTouchBar() {
        if isPresented {
            dismiss()
        } else {
            present()
        }
    }

    func update(snapshots: [AgentKind: AgentStatusSnapshot]) {
        self.latestSnapshots = snapshots
        for (kind, snap) in snapshots {
            cardViews[kind]?.update(snapshot: snap)
        }
        reconcileAnimationTimer()
    }

    func teardown() {
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        setTimerMode(.stopped)
        dismiss()
        if let tray = trayItem {
            ATBSetControlStripPresence(Self.trayItemId, false)
            ATBRemoveSystemTrayItem(tray)
        }
    }

    @objc private func handleScreenSleep() {
        screenAsleep = true
        reconcileAnimationTimer()
    }

    @objc private func handleScreenWake() {
        screenAsleep = false
        reconcileAnimationTimer()
    }

    // MARK: - NSTouchBarDelegate

    func touchBar(_ touchBar: NSTouchBar, makeItemForIdentifier identifier: NSTouchBarItem.Identifier) -> NSTouchBarItem? {
        guard identifier == Self.panelItemId else { return nil }

        let item = NSCustomTouchBarItem(identifier: identifier)
        let stack = NSStackView()
        stack.orientation = .horizontal
        stack.alignment = .centerY
        stack.spacing = 6
        stack.edgeInsets = NSEdgeInsets(top: 0, left: 2, bottom: 0, right: 2)

        cardViews.removeAll()
        for kind in AgentKind.allCases {
            let card = TouchBarCardView(kind: kind, width: 186)
            if let snap = latestSnapshots[kind] {
                card.update(snapshot: snap)
            }
            card.onTap = { [weak self] tapped in
                self?.onCardTapped?(tapped)
            }
            card.onNeedHighFPS = { [weak self] in
                self?.reconcileAnimationTimer()
            }
            card.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                card.widthAnchor.constraint(equalToConstant: 186),
                card.heightAnchor.constraint(equalToConstant: 30),
            ])
            cardViews[kind] = card
            stack.addArrangedSubview(card)
        }

        item.view = stack
        reconcileAnimationTimer()
        return item
    }

    // MARK: - 自适应帧率调度

    private func reconcileAnimationTimer() {
        guard isPresented, !screenAsleep, !cardViews.isEmpty else {
            setTimerMode(.stopped)
            return
        }
        if cardViews.values.contains(where: { $0.needsHighFPS }) {
            setTimerMode(.highFPS)
        } else if cardViews.values.contains(where: { $0.needsLowFPS }) {
            setTimerMode(.lowFPS)
        } else {
            setTimerMode(.stopped)
        }
    }

    private func setTimerMode(_ mode: TimerMode) {
        guard mode != timerMode else { return }
        animTimer?.invalidate()
        animTimer = nil
        timerMode = mode

        let interval: TimeInterval
        switch mode {
        case .stopped:
            return
        case .lowFPS:
            interval = 1.0
        case .highFPS:
            interval = 1.0 / 10.0
        }

        let isHigh = (mode == .highFPS)
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            guard let self else { return }
            for card in self.cardViews.values {
                card.advanceAnimation(isHighFPS: isHigh)
            }
            // 若点击跳动或回中动画刚完成，自动平滑降档到低帧率或停止
            if isHigh && !self.cardViews.values.contains(where: { $0.needsHighFPS }) {
                self.reconcileAnimationTimer()
            }
        }
        timer.tolerance = interval * 0.2
        RunLoop.main.add(timer, forMode: .common)
        animTimer = timer
    }
}
