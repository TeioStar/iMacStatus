import AppKit

/// 网络状态栏项
@MainActor
final class NetworkStatusBarItem: StatusBarItem {
    private let monitor: NetworkMonitor
    private let popoverViewModel: NetworkPopoverViewModel
    private var timer: Timer?
    private var currentMetrics: NetworkMetrics?

    init(title: String = "NET: --") {
        let monitor = NetworkMonitor()
        let metrics = monitor.getCurrentMetrics()
        let popoverViewModel = NetworkPopoverViewModel(
            metrics: metrics,
            interfaces: monitor.allInterfaces,
            primaryInterfaceName: monitor.primaryInterface?.name
        )
        self.monitor = monitor
        self.popoverViewModel = popoverViewModel
        currentMetrics = metrics
        super.init(
            title: title,
            rootView: NetworkPopoverView(
                viewModel: popoverViewModel,
                history: monitor.history
            ),
            contentSize: NSSize(width: 400, height: 600)
        )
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
        updateDisplay()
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
        popoverViewModel.update(
            metrics: metrics,
            interfaces: monitor.allInterfaces,
            primaryInterfaceName: monitor.primaryInterface?.name
        )

        let down = FormatUtils.formatSpeed(metrics.downloadSpeed)
        let up = FormatUtils.formatSpeed(metrics.uploadSpeed)

        let iconStyle = Settings.shared.iconStyle
        let displayMode = Settings.shared.networkMenuBarDisplayMode
        if displayMode != .text {
            let currentActivity = max(metrics.downloadSpeed, metrics.uploadSpeed)
            let overlay = displayMode == .sparkline
                ? "↓\(compactSpeed(metrics.downloadSpeed))"
                : nil
            let samples = monitor.history.dataPoints.map {
                Double(max($0.value.downloadSpeed, $0.value.uploadSpeed))
            }
            if let image = MenuBarRenderer.render(
                mode: displayMode,
                samples: samples,
                color: IconProvider.networkColor,
                overlayText: overlay,
                reservedOverlayWidth: Settings.shared.networkFixedWidth
                    ? MenuBarRenderer.networkOverlayWidth
                    : nil
            ) {
                updateImage(
                    image,
                    accessibilityDescription: "网络 ↓\(down) ↑\(up)，峰值 \(FormatUtils.formatSpeed(currentActivity))"
                )
            }
            return
        }

        if Settings.shared.networkFixedWidth {
            let image = MenuBarRenderer.renderNetworkText(
                downloadBytesPerSecond: metrics.downloadSpeed,
                uploadBytesPerSecond: metrics.uploadSpeed,
                iconStyle: iconStyle
            )
            updateImage(image, accessibilityDescription: "网络 ↓\(down) ↑\(up)")
            return
        }

        switch iconStyle {
        case .emoji:
            let title = "🌐 ↓\(down) ↑\(up)"
            updateTitle(title)

        case .sfSymbols:
            let iconName = IconProvider.networkIcon()
            let color = IconProvider.networkColor

            let attributedString = NSMutableAttributedString()

            if let image = IconProvider.createSymbolImage(systemName: iconName, color: color) {
                let attachment = NSTextAttachment()
                attachment.image = image
                attributedString.append(NSAttributedString(attachment: attachment))
            }

            let valueText = NSAttributedString(
                string: " ↓\(down) ↑\(up)",
                attributes: [
                    .foregroundColor: color,
                    .font: NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
                ]
            )
            attributedString.append(valueText)

            updateAttributedTitle(attributedString)
        }
    }

    // No deinit needed - Timer cleanup handled automatically

    private func compactSpeed(_ bytesPerSecond: UInt64) -> String {
        let units = ["B", "K", "M", "G", "T"]
        var value = Double(bytesPerSecond)
        var unitIndex = 0
        while value >= 1024, unitIndex < units.count - 1 {
            value /= 1024
            unitIndex += 1
        }
        let precision = value >= 10 || unitIndex == 0 ? 0 : 1
        return String(format: "%.*f%@/s", precision, value, units[unitIndex])
    }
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
