import AppKit

/// CPU 状态栏项
final class CPUStatusBarItem: StatusBarItem {
    private let monitor = CPUMonitor()
    private var timer: Timer?

    override init(title: String = "CPU: --") {
        super.init(title: title)
        setupMenu()
        startMonitoring()
    }

    private func setupMenu() {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "CPU 信息", action: nil, keyEquivalent: ""))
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
        let title = String(format: "⚙️ %.1f%%", metrics.usage)
        updateTitle(title)
    }

    deinit {
        timer?.invalidate()
    }
}
