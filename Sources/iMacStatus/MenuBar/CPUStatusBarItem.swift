import AppKit

/// CPU 状态栏项
@MainActor
final class CPUStatusBarItem: StatusBarItem {
    private let monitor: CPUMonitor
    private let processMonitor: ProcessMonitor
    private let popoverViewModel: CPUPopoverViewModel
    private var timer: Timer?
    private var currentMetrics: CPUMetrics?

    init(title: String = "CPU: --") {
        let monitor = CPUMonitor()
        let metrics = monitor.getCurrentMetrics()
        let processMonitor = ProcessMonitor()
        processMonitor.updateProcessList()
        let popoverViewModel = CPUPopoverViewModel(metrics: metrics)
        self.monitor = monitor
        self.processMonitor = processMonitor
        self.popoverViewModel = popoverViewModel
        currentMetrics = metrics

        super.init(
            title: title,
            rootView: PopoverView(
                viewModel: popoverViewModel,
                history: monitor.history,
                processMonitor: processMonitor
            ),
            contentSize: NSSize(width: 380, height: 680)
        )
        setupMenu()
        startMonitoring()
    }

    private func setupMenu() {
        let menu = NSMenu()
        menu.delegate = self
        setMenu(menu)
        // 初始菜单内容会在 menuWillOpen 时构建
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
        let interval = Settings.shared.cpuRefreshInterval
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
        processMonitor.updateProcessList()
        guard let metrics = currentMetrics else { return }

        popoverViewModel.update(with: metrics)
        let displayMode = Settings.shared.cpuMenuBarDisplayMode
        if displayMode != .text {
            let overlay = displayMode == .sparkline
                ? String(format: "%.*f%%", Settings.shared.decimalPlaces, metrics.usage)
                : nil
            let samples = monitor.history.dataPoints.map { $0.value.usage }
            if let image = MenuBarRenderer.render(
                mode: displayMode,
                samples: samples,
                color: IconProvider.cpuColor(usage: metrics.usage),
                maximumValue: 100,
                overlayText: overlay
            ) {
                updateImage(image, accessibilityDescription: String(format: "CPU %.1f%%", metrics.usage))
            }
            return
        }

        let iconStyle = Settings.shared.iconStyle
        let usage = metrics.usage

        switch iconStyle {
        case .emoji:
            let title = String(format: "⚙️ %.1f%%", usage)
            updateTitle(title)

        case .sfSymbols:
            // 创建 SF Symbols 图标 + 彩色文本
            let iconName = IconProvider.cpuIcon(usage: usage)
            let color = IconProvider.cpuColor(usage: usage)

            let attributedString = NSMutableAttributedString()

            // 添加 SF Symbol 图标
            if let image = IconProvider.createSymbolImage(systemName: iconName, color: color) {
                let attachment = NSTextAttachment()
                attachment.image = image
                attributedString.append(NSAttributedString(attachment: attachment))
            }

            // 添加空格和百分比文本
            let valueText = NSAttributedString(
                string: String(format: " %.\(Settings.shared.decimalPlaces)f%%", usage),
                attributes: [
                    .foregroundColor: color,
                    .font: NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
                ]
            )
            attributedString.append(valueText)

            updateAttributedTitle(attributedString)
        }

    }

    isolated deinit {
        timer?.invalidate()
    }
}

// MARK: - NSMenuDelegate

extension CPUStatusBarItem: NSMenuDelegate {
    func menuWillOpen(_ menu: NSMenu) {
        // 菜单即将打开时，重新获取最新数据并重建菜单
        let metrics = monitor.getCurrentMetrics()
        currentMetrics = metrics
        popoverViewModel.update(with: metrics)

        menu.removeAllItems()
        let newMenu = MenuBuilder.buildCPUMenu(metrics: metrics)
        for item in newMenu.items {
            menu.addItem(item)
        }
    }
}
