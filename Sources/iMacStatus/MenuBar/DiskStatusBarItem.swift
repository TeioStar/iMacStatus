import AppKit

/// 磁盘状态栏项
@MainActor
final class DiskStatusBarItem: StatusBarItem {
    private let monitor: DiskMonitor
    private let popoverViewModel: DiskPopoverViewModel
    private var timer: Timer?
    private var currentDisks: [DiskMetrics] = []

    init(title: String = "DISK: --") {
        let monitor = DiskMonitor()
        let disks = monitor.getCurrentMetrics()
        let popoverViewModel = DiskPopoverViewModel(disks: disks)
        self.monitor = monitor
        self.popoverViewModel = popoverViewModel
        currentDisks = disks
        super.init(
            title: title,
            rootView: DiskPopoverView(viewModel: popoverViewModel),
            contentSize: NSSize(width: 400, height: 620)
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
        popoverViewModel.update(with: currentDisks)
        // 明确选择根分区 "/"
        guard let rootDisk = currentDisks.first(where: { $0.mountPath == "/" }) ?? currentDisks.first else {
            updateTitle("💾 --")
            return
        }

        let free = FormatUtils.formatBytes(rootDisk.free)
        let percentage = (Double(rootDisk.used) / Double(rootDisk.total)) * 100

        let iconStyle = Settings.shared.iconStyle
        let displayMode = Settings.shared.diskMenuBarDisplayMode
        if displayMode != .text {
            let overlay = displayMode == .sparkline
                ? String(format: "%.*f%%", Settings.shared.decimalPlaces, percentage)
                : nil
            let samples = monitor.history.dataPoints.map { $0.value.usagePercentage }
            if let image = MenuBarRenderer.render(
                mode: displayMode,
                samples: samples,
                color: IconProvider.diskColor(percentage: percentage),
                maximumValue: 100,
                overlayText: overlay
            ) {
                updateImage(image, accessibilityDescription: String(format: "磁盘已用 %.1f%%", percentage))
            }
            return
        }

        switch iconStyle {
        case .emoji:
            let title = "💾 \(free)"
            updateTitle(title)

        case .sfSymbols:
            let iconName = IconProvider.diskIcon(percentage: percentage)
            let color = IconProvider.diskColor(percentage: percentage)

            let attributedString = NSMutableAttributedString()

            if let image = IconProvider.createSymbolImage(systemName: iconName, color: color) {
                let attachment = NSTextAttachment()
                attachment.image = image
                attributedString.append(NSAttributedString(attachment: attachment))
            }

            let valueText = NSAttributedString(
                string: " \(free)",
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
