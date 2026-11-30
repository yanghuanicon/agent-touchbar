import AppKit
import Foundation

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let monitor = AgentDataMonitor()
    private let touchBarManager = TouchBarManager()
    private var menuBarController: MenuBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 单实例保护：若已有旧实例在跑，先优雅退出旧实例避免双图标
        let currentPID = ProcessInfo.processInfo.processIdentifier
        let bundleId = Bundle.main.bundleIdentifier ?? "com.agenttouchbar.app"
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: bundleId) {
            if app.processIdentifier != currentPID {
                app.terminate()
            }
        }

        let menuCtrl = MenuBarController(monitor: monitor, touchBarManager: touchBarManager)
        self.menuBarController = menuCtrl

        touchBarManager.onCardTapped = { [weak menuCtrl] kind in
            menuCtrl?.focusApp(for: kind)
        }

        monitor.onUpdate = { [weak self] snapshots in
            self?.touchBarManager.update(snapshots: snapshots)
            self?.menuBarController?.update(snapshots: snapshots)
        }

        touchBarManager.setupAndPresent()
        monitor.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        monitor.stop()
        touchBarManager.teardown()
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory) // 不占 Dock 栏，仅驻留 Touch Bar 与顶部菜单栏
let delegate = AppDelegate()
app.delegate = delegate
app.run()
