import AppKit

/// 状态栏项基类
@MainActor
class StatusBarItem {
    let statusItem: NSStatusItem
    private let button: NSStatusBarButton

    init(title: String) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else {
            fatalError("Status bar button is nil")
        }
        self.button = button
        button.title = title
    }

    func updateTitle(_ title: String) {
        button.title = title
    }

    func setMenu(_ menu: NSMenu) {
        statusItem.menu = menu
    }
}
