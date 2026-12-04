import AppKit

/// 网络状态栏项
final class NetworkStatusBarItem: StatusBarItem {
    private let monitor = NetworkMonitor()
    private var timer: Timer?

    override init(title: String = "NET: --") {
        super.init(title: title)
        setupMenu()
        startMonitoring()
    }

    private func setupMenu() {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "网络信息", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "退出", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        setMenu(menu)
    }

    private func startMonitoring() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateDisplay()
        }
        timer?.tolerance = 0.05
        updateDisplay()
    }

    private func updateDisplay() {
        let metrics = monitor.getCurrentMetrics()
        let down = FormatUtils.formatSpeed(metrics.downloadSpeed)
        let up = FormatUtils.formatSpeed(metrics.uploadSpeed)
        let title = "🌐 ↓\(down) ↑\(up)"
        updateTitle(title)
    }

    deinit {
        timer?.invalidate()
    }
}
