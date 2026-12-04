import AppKit

/// 磁盘状态栏项
@MainActor
final class DiskStatusBarItem: StatusBarItem {
    private let monitor = DiskMonitor()
    private var timer: Timer?
    private var currentDisks: [DiskMetrics] = []

    override init(title: String = "DISK: --") {
        super.init(title: title)
        setupMenu()
        startMonitoring()
    }

    private func setupMenu() {
        let menu = NSMenu()
        menu.delegate = self
        setMenu(menu)
    }

    private func startMonitoring() {
        // 订阅设置变更通知
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleSettingsChange),
            name: .settingsDidChange,
            object: nil
        )

        recreateTimer()
        updateDisplay()
    }

    @objc private func handleSettingsChange() {
        recreateTimer()
    }

    private func recreateTimer() {
        timer?.invalidate()
        let interval = Settings.shared.diskRefreshInterval
        timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            MainActor.assumeIsolated {
                self.updateDisplay()
            }
        }
        if let timer = timer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    private func updateDisplay() {
        currentDisks = monitor.getCurrentMetrics()
        // 明确选择根分区 "/"
        guard let rootDisk = currentDisks.first(where: { $0.mountPath == "/" }) ?? currentDisks.first else {
            updateTitle("💾 --")
            return
        }

        let free = FormatUtils.formatBytes(rootDisk.free)
        let title = "💾 \(free)"
        updateTitle(title)
    }

    // No deinit needed - Timer cleanup handled automatically
}

// MARK: - NSMenuDelegate

extension DiskStatusBarItem: NSMenuDelegate {
    func menuWillOpen(_ menu: NSMenu) {
        let disks = self.monitor.getCurrentMetrics()
        self.currentDisks = disks

        menu.removeAllItems()
        let newMenu = MenuBuilder.buildDiskMenu(disks: disks)
        for item in newMenu.items {
            menu.addItem(item)
        }
    }
}
