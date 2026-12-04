import AppKit

/// 网络状态栏项
@MainActor
final class NetworkStatusBarItem: StatusBarItem {
    private let monitor = NetworkMonitor()
    private var timer: Timer?
    private var currentMetrics: NetworkMetrics?

    override init(title: String = "NET: --") {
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
        let interval = Settings.shared.networkRefreshInterval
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
        currentMetrics = monitor.getCurrentMetrics()
        guard let metrics = currentMetrics else { return }
        let down = FormatUtils.formatSpeed(metrics.downloadSpeed)
        let up = FormatUtils.formatSpeed(metrics.uploadSpeed)
        let title = "🌐 ↓\(down) ↑\(up)"
        updateTitle(title)
    }

    // No deinit needed - Timer cleanup handled automatically
}

// MARK: - NSMenuDelegate

extension NetworkStatusBarItem: NSMenuDelegate {
    func menuWillOpen(_ menu: NSMenu) {
        let metrics = self.monitor.getCurrentMetrics()
        self.currentMetrics = metrics

        menu.removeAllItems()
        let newMenu = MenuBuilder.buildNetworkMenu(metrics: metrics)
        for item in newMenu.items {
            menu.addItem(item)
        }
    }
}
