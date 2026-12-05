import AppKit

/// 菜单构建工具类
@MainActor
final class MenuBuilder {

    // MARK: - CPU Menu

    static func buildCPUMenu(metrics: CPUMetrics) -> NSMenu {
        let menu = NSMenu()

        // 标题项 - 显示当前 CPU 使用率
        let titleItem = NSMenuItem(
            title: String(format: "⚙️ CPU: %.1f%%", metrics.usage),
            action: nil,
            keyEquivalent: ""
        )
        titleItem.isEnabled = false
        menu.addItem(titleItem)

        menu.addItem(NSMenuItem.separator())

        // 数据明细
        menu.addItem(createInfoItem("核心数", "\(metrics.coreCount)"))
        menu.addItem(createInfoItem("线程数", "\(metrics.threadCount)"))
        menu.addItem(createInfoItem("用户态", String(format: "%.1f%%", metrics.user)))
        menu.addItem(createInfoItem("系统态", String(format: "%.1f%%", metrics.system)))
        menu.addItem(createInfoItem("空闲", String(format: "%.1f%%", metrics.idle)))

        menu.addItem(NSMenuItem.separator())

        // 操作项
        addActionItems(to: menu)

        return menu
    }

    // MARK: - Memory Menu

    static func buildMemoryMenu(metrics: MemoryMetrics) -> NSMenu {
        let menu = NSMenu()

        // 标题项
        let usedStr = FormatUtils.formatBytes(metrics.used)
        let totalStr = FormatUtils.formatBytes(metrics.total)
        let titleItem = NSMenuItem(
            title: String(format: "🧠 内存: %@ / %@ (%.1f%%)", usedStr, totalStr, metrics.usagePercentage),
            action: nil,
            keyEquivalent: ""
        )
        titleItem.isEnabled = false
        menu.addItem(titleItem)

        menu.addItem(NSMenuItem.separator())

        // 数据明细
        menu.addItem(createInfoItem("活跃内存", FormatUtils.formatBytes(metrics.active)))
        menu.addItem(createInfoItem("联动内存", FormatUtils.formatBytes(metrics.wired)))
        menu.addItem(createInfoItem("压缩内存", FormatUtils.formatBytes(metrics.compressed)))
        menu.addItem(createInfoItem("非活跃", FormatUtils.formatBytes(metrics.inactive)))
        menu.addItem(createInfoItem("可用", FormatUtils.formatBytes(metrics.free)))

        if metrics.swapUsed > 0 {
            menu.addItem(createInfoItem("交换区", FormatUtils.formatBytes(metrics.swapUsed)))
        }

        menu.addItem(createInfoItem("内存压力", metrics.pressureStatus))

        menu.addItem(NSMenuItem.separator())

        // 操作项
        addActionItems(to: menu)

        return menu
    }

    // MARK: - Network Menu

    static func buildNetworkMenu(metrics: NetworkMetrics) -> NSMenu {
        let menu = NSMenu()

        // 标题项
        let downStr = FormatUtils.formatSpeed(metrics.downloadSpeed)
        let upStr = FormatUtils.formatSpeed(metrics.uploadSpeed)
        let titleItem = NSMenuItem(
            title: "🌐 网络: ↓\(downStr) ↑\(upStr)",
            action: nil,
            keyEquivalent: ""
        )
        titleItem.isEnabled = false
        menu.addItem(titleItem)

        menu.addItem(NSMenuItem.separator())

        // 数据明细
        menu.addItem(createInfoItem("接口", metrics.interfaceName))
        menu.addItem(createInfoItem("下载速率", FormatUtils.formatSpeed(metrics.downloadSpeed)))
        menu.addItem(createInfoItem("上传速率", FormatUtils.formatSpeed(metrics.uploadSpeed)))

        menu.addItem(NSMenuItem.separator())

        menu.addItem(createInfoItem("总下载", FormatUtils.formatBytes(metrics.totalDownload)))
        menu.addItem(createInfoItem("总上传", FormatUtils.formatBytes(metrics.totalUpload)))

        menu.addItem(NSMenuItem.separator())

        // 操作项
        addActionItems(to: menu)

        return menu
    }

    // MARK: - Disk Menu

    static func buildDiskMenu(disks: [DiskMetrics]) -> NSMenu {
        let menu = NSMenu()

        // 标题项 - 显示根分区信息
        if let rootDisk = disks.first(where: { $0.mountPath == "/" }) ?? disks.first {
            let freeStr = FormatUtils.formatBytes(rootDisk.free)
            let totalStr = FormatUtils.formatBytes(rootDisk.total)
            let titleItem = NSMenuItem(
                title: String(format: "💾 磁盘: %@ / %@ 可用 (%.1f%% 已用)", freeStr, totalStr, rootDisk.usagePercentage),
                action: nil,
                keyEquivalent: ""
            )
            titleItem.isEnabled = false
            menu.addItem(titleItem)
        } else {
            let titleItem = NSMenuItem(title: "💾 磁盘", action: nil, keyEquivalent: "")
            titleItem.isEnabled = false
            menu.addItem(titleItem)
        }

        menu.addItem(NSMenuItem.separator())

        // 各卷详细信息
        for disk in disks {
            let diskName = disk.name.isEmpty ? disk.mountPath : disk.name
            let usedStr = FormatUtils.formatBytes(disk.used)
            let totalStr = FormatUtils.formatBytes(disk.total)

            let diskItem = NSMenuItem(
                title: String(format: "%@: %@ / %@ (%.1f%%)",
                              diskName, usedStr, totalStr, disk.usagePercentage),
                action: nil,
                keyEquivalent: ""
            )
            diskItem.isEnabled = false
            menu.addItem(diskItem)
        }

        menu.addItem(NSMenuItem.separator())

        // 操作项
        addActionItems(to: menu)

        return menu
    }

    // MARK: - Power Menu

    static func buildPowerMenu(metrics: PowerMetrics) -> NSMenu {
        let menu = NSMenu()
        let title = metrics.totalWatts.map {
            String(format: "⚡ 功耗: %.1f W", $0)
        } ?? "⚡ 功耗: —"
        let titleItem = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        titleItem.isEnabled = false
        menu.addItem(titleItem)

        if let components = metrics.breakdown?.availableComponents, !components.isEmpty {
            menu.addItem(NSMenuItem.separator())
            for component in components {
                menu.addItem(createInfoItem(component.name, String(format: "%.1f W", component.watts)))
            }
        }

        menu.addItem(NSMenuItem.separator())
        addActionItems(to: menu)
        return menu
    }

    // MARK: - Helper Methods

    /// 创建信息项（左对齐标签，右对齐值）
    private static func createInfoItem(_ label: String, _ value: String) -> NSMenuItem {
        let item = NSMenuItem(
            title: "\(label): \(value)",
            action: nil,
            keyEquivalent: ""
        )
        item.isEnabled = false
        return item
    }

    /// 添加通用操作项
    private static func addActionItems(to menu: NSMenu) {
        // 打开活动监视器
        let activityMonitorItem = NSMenuItem(
            title: "打开活动监视器",
            action: #selector(MenuActionTarget.openActivityMonitor),
            keyEquivalent: ""
        )
        activityMonitorItem.target = MenuActionTarget.shared
        menu.addItem(activityMonitorItem)

        // 刷新（暂不实现，因为数据自动更新）
        let refreshItem = NSMenuItem(
            title: "刷新",
            action: #selector(MenuActionTarget.refresh),
            keyEquivalent: "r"
        )
        refreshItem.target = MenuActionTarget.shared
        menu.addItem(refreshItem)

        menu.addItem(NSMenuItem.separator())

        // 设置
        let settingsItem = NSMenuItem(
            title: "设置...",
            action: #selector(MenuActionTarget.showSettings),
            keyEquivalent: ","
        )
        settingsItem.target = MenuActionTarget.shared
        menu.addItem(settingsItem)

        // 关于
        let aboutItem = NSMenuItem(
            title: "关于 iMacStatus",
            action: #selector(MenuActionTarget.showAbout),
            keyEquivalent: ""
        )
        aboutItem.target = MenuActionTarget.shared
        menu.addItem(aboutItem)

        menu.addItem(NSMenuItem.separator())

        // 退出
        let quitItem = NSMenuItem(
            title: "退出 iMacStatus",
            action: #selector(MenuActionTarget.quitApplication),
            keyEquivalent: "q"
        )
        quitItem.target = MenuActionTarget.shared
        menu.addItem(quitItem)
    }
}

// MARK: - Menu Action Target

/// 菜单操作目标（处理菜单项点击事件）
@MainActor
final class MenuActionTarget: NSObject {
    static let shared = MenuActionTarget()

    private override init() {
        super.init()
    }

    @objc func openActivityMonitor() {
        SystemActions.openActivityMonitor()
    }

    @objc func refresh() {
        // 刷新操作 - 因为数据本身就在自动更新，这里只是一个占位
        // 实际上菜单打开时会重建，所以总是显示最新数据
    }

    @objc func showSettings() {
        SystemActions.showSettings()
    }

    @objc func showAbout() {
        SystemActions.showAbout()
    }

    @objc func quitApplication() {
        SystemActions.quitApplication()
    }
}
