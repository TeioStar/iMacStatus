import AppKit

/// 磁盘状态栏项
final class DiskStatusBarItem: StatusBarItem {
    private let monitor = DiskMonitor()
    private var timer: Timer?

    override init(title: String = "DISK: --") {
        super.init(title: title)
        setupMenu()
        startMonitoring()
    }

    private func setupMenu() {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "磁盘信息", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "退出", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        setMenu(menu)
    }

    private func startMonitoring() {
        timer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            self?.updateDisplay()
        }
        timer?.tolerance = 0.2
        updateDisplay()
    }

    private func updateDisplay() {
        let disks = monitor.getCurrentMetrics()
        // 明确选择根分区 "/"
        guard let rootDisk = disks.first(where: { $0.mountPath == "/" }) ?? disks.first else {
            updateTitle("💾 --")
            return
        }

        let free = FormatUtils.formatBytes(rootDisk.free)
        let title = "💾 \(free)"
        updateTitle(title)
    }

}
