import AppKit
import Foundation

/// 系统操作工具类
@MainActor
struct SystemActions {

    /// 打开活动监视器
    static func openActivityMonitor() {
        let activityMonitorPath = "/System/Applications/Utilities/Activity Monitor.app"
        NSWorkspace.shared.open(URL(fileURLWithPath: activityMonitorPath))
    }

    /// 显示关于对话框
    static func showAbout() {
        let alert = NSAlert()
        alert.messageText = "关于 iMacStatus"
        alert.informativeText = """
        版本: 1.0.0
        macOS 系统监控工具

        模仿 iStat Menus 风格的系统状态监控
        """
        alert.alertStyle = .informational
        alert.addButton(withTitle: "确定")
        alert.runModal()
    }

    /// 打开设置窗口
    static func showSettings() {
        NotificationCenter.default.post(name: .openSettings, object: nil)
    }

    /// 退出应用
    static func quitApplication() {
        NSApplication.shared.terminate(nil)
    }
}
