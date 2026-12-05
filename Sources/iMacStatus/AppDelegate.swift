import AppKit
import SwiftUI

/// 应用委托,管理整个应用生命周期
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var cpuItem: CPUStatusBarItem?
    private var memoryItem: MemoryStatusBarItem?
    private var networkItem: NetworkStatusBarItem?
    private var diskItem: DiskStatusBarItem?
    private var powerItem: PowerStatusBarItem?
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 初始化设置
        _ = Settings.shared

        // 按 CPU、内存、网络、磁盘、功耗的顺序注册状态栏项目。
        cpuItem = CPUStatusBarItem()
        memoryItem = MemoryStatusBarItem()
        networkItem = NetworkStatusBarItem()
        diskItem = DiskStatusBarItem()
        updatePowerItemVisibility()

        // 注册打开设置窗口的通知
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(openSettingsWindow),
            name: .openSettings,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleSettingsChange),
            name: .settingsDidChange,
            object: nil
        )

        print("iMacStatus 已启动")
    }

    @objc private func handleSettingsChange() {
        updatePowerItemVisibility()
    }

    private func updatePowerItemVisibility() {
        if Settings.shared.powerItemVisible {
            if powerItem == nil {
                powerItem = PowerStatusBarItem()
            }
        } else if let powerItem {
            powerItem.removeFromStatusBar()
            self.powerItem = nil
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        print("iMacStatus 已退出")
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        return true
    }

    /// 打开设置窗口
    @objc func openSettingsWindow() {
        if let window = settingsWindow {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let settingsView = SettingsView()
        let hostingController = NSHostingController(rootView: settingsView)

        let window = NSWindow(contentViewController: hostingController)
        window.title = "iMacStatus 设置"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.center()
        window.isReleasedWhenClosed = false

        settingsWindow = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

// MARK: - 通知名称
extension Notification.Name {
    static let openSettings = Notification.Name("openSettings")
}
