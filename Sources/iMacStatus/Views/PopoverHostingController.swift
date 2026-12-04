import AppKit
import SwiftUI

/// 使用 `NSPopover` 承载 SwiftUI 内容，并集中处理显示与关闭行为。
@MainActor
final class PopoverHostingController {
    private let popover: NSPopover

    var isShown: Bool {
        popover.isShown
    }

    init<Content: View>(rootView: Content, contentSize: NSSize = NSSize(width: 300, height: 220)) {
        let hostingView = NSHostingView(rootView: rootView)
        hostingView.frame = NSRect(origin: .zero, size: contentSize)

        let contentViewController = NSViewController()
        contentViewController.view = hostingView

        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.contentSize = contentSize
        popover.contentViewController = contentViewController
        self.popover = popover
    }

    func show(relativeTo button: NSStatusBarButton) {
        guard !popover.isShown else {
            return
        }

        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)

        // 添加淡入动画
        if let contentView = popover.contentViewController?.view {
            contentView.alphaValue = 0
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.2
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                contentView.animator().alphaValue = 1
            }
        }
    }

    func close() {
        popover.performClose(nil)
    }
}
