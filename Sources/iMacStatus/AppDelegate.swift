import AppKit

/// 应用委托,管理整个应用生命周期
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var cpuItem: CPUStatusBarItem?
    private var memoryItem: MemoryStatusBarItem?
    private var networkItem: NetworkStatusBarItem?
    private var diskItem: DiskStatusBarItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 创建状态栏项目
        cpuItem = CPUStatusBarItem()
        memoryItem = MemoryStatusBarItem()
        networkItem = NetworkStatusBarItem()
        diskItem = DiskStatusBarItem()

        print("iMacStatus 已启动")
    }

    func applicationWillTerminate(_ notification: Notification) {
        print("iMacStatus 已退出")
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        return true
    }
}
