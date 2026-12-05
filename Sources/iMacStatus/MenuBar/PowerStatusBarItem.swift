import AppKit

/// 系统总功耗状态栏项。
@MainActor
final class PowerStatusBarItem: StatusBarItem {
    private let monitor: PowerMonitor
    private let popoverViewModel: PowerPopoverViewModel
    private var timer: Timer?
    private var currentMetrics: PowerMetrics

    init(title: String = "⚡ — W") {
        let monitor = PowerMonitor()
        let metrics = monitor.getCurrentMetrics()
        let popoverViewModel = PowerPopoverViewModel(metrics: metrics)
        self.monitor = monitor
        self.popoverViewModel = popoverViewModel
        currentMetrics = metrics

        super.init(
            title: title,
            rootView: PowerPopoverView(viewModel: popoverViewModel, history: monitor.history),
            contentSize: NSSize(width: 380, height: 510)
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
        updateDisplay()
    }

    private func recreateTimer() {
        timer?.invalidate()
        timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            MainActor.assumeIsolated {
                self.updateDisplay()
            }
        }
        if let timer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    private func updateDisplay() {
        currentMetrics = monitor.getCurrentMetrics()
        popoverViewModel.update(with: currentMetrics)

        let watts = currentMetrics.totalWatts
        let displayMode = Settings.shared.powerMenuBarDisplayMode
        let accessibilityDescription = watts.map {
            String(format: "系统功耗 %.1f W", $0)
        } ?? "系统功耗不可用"

        if displayMode == .text {
            let image = MenuBarRenderer.renderPowerText(
                watts: watts,
                iconStyle: Settings.shared.iconStyle
            )
            updateImage(image, accessibilityDescription: accessibilityDescription)
            return
        }

        let samples = monitor.history.dataPoints.compactMap { $0.value.totalWatts }
        let overlay = displayMode == .sparkline
            ? watts.map { String(format: "%.1f W", $0) } ?? "—"
            : nil
        if let image = MenuBarRenderer.render(
            mode: displayMode,
            samples: samples,
            color: .systemOrange,
            overlayText: overlay,
            reservedOverlayWidth: MenuBarRenderer.powerOverlayWidth
        ) {
            updateImage(image, accessibilityDescription: accessibilityDescription)
        }
    }

    isolated deinit {
        timer?.invalidate()
    }
}

extension PowerStatusBarItem: NSMenuDelegate {
    func menuWillOpen(_ menu: NSMenu) {
        currentMetrics = monitor.getCurrentMetrics()
        popoverViewModel.update(with: currentMetrics)

        menu.removeAllItems()
        let newMenu = MenuBuilder.buildPowerMenu(metrics: currentMetrics)
        for item in newMenu.items {
            menu.addItem(item)
        }
    }
}
