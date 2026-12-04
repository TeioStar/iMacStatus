# Task 1: Popover 详细面板核心框架

## 目标
实现 iStat Menus 风格的 Popover 详细面板核心框架。

## 具体要求

### 1. 创建 Popover 视图框架
- 使用 AppKit 的 `NSPopover` 作为容器
- 使用 SwiftUI 实现 Popover 内部内容（通过 `NSHostingView`）
- Popover 应该在点击外部时自动关闭
- 支持 `@MainActor` 并发安全

### 2. 修改 StatusBarItem 支持 Popover
- 左键点击状态栏图标弹出 Popover
- 右键点击显示菜单
- 修改 `Sources/iMacStatus/MenuBar/StatusBarItem.swift` 添加 Popover 支持

### 3. 建立数据传递机制
- Monitor 的数据能实时流向 Popover
- 使用 `@Published` 或 `ObservableObject` 实现响应式更新

## 交付物

1. **Sources/iMacStatus/Views/PopoverView.swift**
   - SwiftUI 主视图
   - 显示基本的 CPU 信息（即使简单）
   
2. **Sources/iMacStatus/Views/PopoverHostingController.swift**
   - NSPopover 管理类
   - 处理 Popover 的显示/隐藏逻辑
   
3. **更新 Sources/iMacStatus/MenuBar/StatusBarItem.swift**
   - 添加 `showPopover()` 方法
   - 区分左键/右键点击
   
4. **更新至少一个 StatusBarItem 子类**
   - 如 CPUStatusBarItem.swift
   - 集成 Popover 功能

## 技术细节

### StatusBarItem 修改示例
```swift
@MainActor
class StatusBarItem {
    let statusItem: NSStatusItem
    private let button: NSStatusBarButton
    private var popover: NSPopover?
    
    func showPopover() {
        // 创建并显示 popover
    }
    
    func setupClickHandlers() {
        // 左键 -> Popover
        // 右键 -> Menu
    }
}
```

### Popover 内容示例
```swift
import SwiftUI

struct CPUPopoverView: View {
    @ObservedObject var monitor: CPUMonitorObservable
    
    var body: some View {
        VStack {
            Text("CPU: \(monitor.usage, specifier: "%.1f")%")
            // 更多内容...
        }
        .frame(width: 300, height: 200)
        .padding()
    }
}
```

## 验证标准

1. ✅ 运行 `swift run`，点击 CPU 状态栏图标能弹出 Popover
2. ✅ Popover 显示基本内容（即使是简单的"Hello CPU"文本）
3. ✅ 点击外部或按 ESC 能关闭 Popover
4. ✅ 右键仍能显示菜单
5. ✅ 编译无错误，无 Swift 6 并发警告
6. ✅ 不破坏现有功能

## 注意事项

- 参考当前代码风格，使用 `@MainActor` 标记
- Popover 内容暂时可以简单，后续任务会添加图表
- 确保不破坏现有的菜单功能
- 保持代码简洁，遵循 Swift 6 并发安全规范

## 参考资源

- 当前项目位于：`/Users/tkds/orca/workspaces/iMacStaus/iStat交互复刻`
- 现有代码结构清晰，可参考 `CPUStatusBarItem.swift` 的实现风格
