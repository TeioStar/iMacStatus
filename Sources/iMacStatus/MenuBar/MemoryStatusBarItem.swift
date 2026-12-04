import AppKit

/// 内存状态栏项
final class MemoryStatusBarItem: StatusBarItem {
    private let monitor = MemoryMonitor()
    private var timer: Timer?

    override init(title: String = "MEM: --") {
        super.init(title: title)
        setupMenu()
        startMonitoring()
    }

    private func setupMenu() {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "内存信息", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "退出", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        setMenu(menu)
    }

    private func startMonitoring() {
        timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            self?.updateDisplay()
        }
        timer?.tolerance = 0.1
        updateDisplay()
    }

    private func updateDisplay() {
        let metrics = monitor.getCurrentMetrics()
        let used = FormatUtils.formatBytes(metrics.used)
        let title = "🧠 \(used)"
        updateTitle(title)
    }

    deinit {
        timer?.invalidate()
    }
}
