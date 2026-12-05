import AppKit
import SwiftUI

/// 状态栏项基类
@MainActor
class StatusBarItem: NSObject {
    let statusItem: NSStatusItem
    private let button: NSStatusBarButton
    private var popoverController: PopoverHostingController?
    private var contextMenu: NSMenu?

    init<Content: View>(
        title: String,
        rootView: Content,
        contentSize: NSSize
    ) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else {
            fatalError("Status bar button is nil")
        }
        self.button = button
        popoverController = PopoverHostingController(
            rootView: rootView,
            contentSize: contentSize
        )
        super.init()
        button.title = title
        setupClickHandlers()
    }

    func updateTitle(_ title: String) {
        button.image = nil
        button.imagePosition = .noImage
        button.attributedTitle = NSAttributedString(string: "")
        button.title = title
    }

    /// 更新状态栏按钮的 attributed title（支持彩色图标+文本）
    func updateAttributedTitle(_ attributedTitle: NSAttributedString) {
        button.image = nil
        button.imagePosition = .noImage
        button.title = ""
        button.attributedTitle = attributedTitle
    }

    /// 使用自绘图形更新状态栏，并清除先前的文字状态。
    func updateImage(_ image: NSImage, accessibilityDescription: String) {
        image.accessibilityDescription = accessibilityDescription
        button.title = ""
        button.attributedTitle = NSAttributedString(string: "")
        button.image = image
        button.imagePosition = .imageOnly
    }

    func setMenu(_ menu: NSMenu) {
        contextMenu = menu
    }

    func removeFromStatusBar() {
        popoverController?.close()
        NSStatusBar.system.removeStatusItem(statusItem)
    }

    func showPopover() {
        popoverController?.show(relativeTo: button)
    }

    private func setupClickHandlers() {
        button.target = self
        button.action = #selector(handleClick)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    @objc private func handleClick() {
        guard let event = NSApp.currentEvent else {
            return
        }

        if event.type == .rightMouseUp {
            showContextMenu()
        } else if popoverController?.isShown == true {
            popoverController?.close()
        } else {
            showPopover()
        }
    }

    private func showContextMenu() {
        guard let contextMenu else {
            return
        }

        popoverController?.close()
        statusItem.menu = contextMenu
        button.performClick(nil)
        statusItem.menu = nil
    }
}
