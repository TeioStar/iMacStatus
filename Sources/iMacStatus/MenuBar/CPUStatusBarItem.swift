import AppKit

/// CPU 状态栏项
@MainActor
final class CPUStatusBarItem: StatusBarItem {
    private let monitor: CPUMonitor
    private let memoryMonitor: MemoryMonitor
    private let networkMonitor: NetworkMonitor
    private let diskMonitor: DiskMonitor
    private let processMonitor: ProcessMonitor
    private let popoverViewModel: CPUPopoverViewModel
    private var timer: Timer?
    private var currentMetrics: CPUMetrics?

    override init(title: String = "CPU: --") {
        let monitor = CPUMonitor()
        let metrics = monitor.getCurrentMetrics()
        let memoryMonitor = MemoryMonitor()
        let networkMonitor = NetworkMonitor()
        let diskMonitor = DiskMonitor()
        let processMonitor = ProcessMonitor()
        let memoryMetrics = memoryMonitor.getCurrentMetrics()
        _ = networkMonitor.getCurrentMetrics()
        let disks = diskMonitor.getCurrentMetrics()
        processMonitor.updateProcessList()
        let popoverViewModel = CPUPopoverViewModel(
            metrics: metrics,
            memoryMetrics: memoryMetrics,
            networkInterfaces: networkMonitor.allInterfaces,
            primaryInterfaceName: networkMonitor.primaryInterface?.name,
            disks: disks
        )
        self.monitor = monitor
        self.memoryMonitor = memoryMonitor
        self.networkMonitor = networkMonitor
        self.diskMonitor = diskMonitor
        self.processMonitor = processMonitor
        self.popoverViewModel = popoverViewModel
        currentMetrics = metrics

        let popoverController = PopoverHostingController(
            rootView: PopoverView(
                viewModel: popoverViewModel,
                history: monitor.history,
                processMonitor: processMonitor
            ),
            contentSize: NSSize(width: 380, height: 680)
        )
        super.init(title: title)
        setPopoverController(popoverController)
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
        let memoryMetrics = memoryMonitor.getCurrentMetrics()
        _ = networkMonitor.getCurrentMetrics()
        let disks = diskMonitor.getCurrentMetrics()
        processMonitor.updateProcessList()
        guard let metrics = currentMetrics else { return }

        // 根据 iconStyle 设置决定显示方式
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

        popoverViewModel.update(with: metrics)
        popoverViewModel.updateDetails(
            memoryMetrics: memoryMetrics,
            networkInterfaces: networkMonitor.allInterfaces,
            primaryInterfaceName: networkMonitor.primaryInterface?.name,
            disks: disks
        )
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
