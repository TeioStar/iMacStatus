import AppKit

/// 内存状态栏项
@MainActor
final class MemoryStatusBarItem: StatusBarItem {
    private let monitor: MemoryMonitor
    private let popoverViewModel: MemoryPopoverViewModel
    private var timer: Timer?
    private var currentMetrics: MemoryMetrics?

    init(title: String = "MEM: --") {
        let monitor = MemoryMonitor()
        let metrics = monitor.getCurrentMetrics()
        let popoverViewModel = MemoryPopoverViewModel(metrics: metrics)
        self.monitor = monitor
        self.popoverViewModel = popoverViewModel
        currentMetrics = metrics
        super.init(
            title: title,
            rootView: MemoryPopoverView(
                viewModel: popoverViewModel,
                history: monitor.history
            ),
            contentSize: NSSize(width: 380, height: 600)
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
        let interval = Settings.shared.memoryRefreshInterval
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
        popoverViewModel.update(with: metrics)

        let used = FormatUtils.formatBytes(metrics.used)
        let percentage = metrics.usagePercentage

        let iconStyle = Settings.shared.iconStyle
        let displayMode = Settings.shared.memoryMenuBarDisplayMode
        if displayMode != .text {
            let overlay = displayMode == .sparkline
                ? String(format: "%.*f%%", Settings.shared.decimalPlaces, percentage)
                : nil
            let samples = monitor.history.dataPoints.map { $0.value.usagePercentage }
            if let image = MenuBarRenderer.render(
                mode: displayMode,
                samples: samples,
                color: IconProvider.memoryColor(percentage: percentage),
                maximumValue: 100,
                overlayText: overlay
            ) {
                updateImage(image, accessibilityDescription: String(format: "内存 %.1f%%", percentage))
            }
            return
        }

        switch iconStyle {
        case .emoji:
            let title = "🧠 \(used)"
            updateTitle(title)

        case .sfSymbols:
            let iconName = IconProvider.memoryIcon(percentage: percentage)
            let color = IconProvider.memoryColor(percentage: percentage)

            let attributedString = NSMutableAttributedString()

            if let image = IconProvider.createSymbolImage(systemName: iconName, color: color) {
                let attachment = NSTextAttachment()
                attachment.image = image
                attributedString.append(NSAttributedString(attachment: attachment))
            }

            let valueText = NSAttributedString(
                string: " \(used)",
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
}

// MARK: - NSMenuDelegate

extension MemoryStatusBarItem: NSMenuDelegate {
    func menuWillOpen(_ menu: NSMenu) {
        let metrics = self.monitor.getCurrentMetrics()
        self.currentMetrics = metrics

        menu.removeAllItems()
        let newMenu = MenuBuilder.buildMemoryMenu(metrics: metrics)
        for item in newMenu.items {
            menu.addItem(item)
        }
    }
}
