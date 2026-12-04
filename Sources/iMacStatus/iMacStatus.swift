import AppKit

@main
@MainActor
struct iMacStatusApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate

        // 设置为菜单栏应用(无Dock图标)
        app.setActivationPolicy(.accessory)

        // 运行应用
        app.run()
    }
}
