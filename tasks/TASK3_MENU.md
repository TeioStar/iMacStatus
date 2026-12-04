# Task 3: 增强菜单系统

## 目标
增强当前的菜单系统，实现 iStat Menus 风格的丰富交互菜单。

## 具体要求

### 1. 重构菜单结构
- 从简单菜单升级为层级化、动态更新的菜单
- 菜单项实时显示数据（如 CPU 百分比每 2 秒更新）
- 使用 AppKit NSMenu 和 NSMenuItem

### 2. 添加快捷操作
- "打开活动监视器" - 启动 Activity Monitor.app
- "刷新" - 立即触发数据更新
- "设置..." - 占位（后续连接真实设置窗口）
- "关于" - 显示简单 alert
- "退出" - 关闭应用

### 3. 实现动态更新
- 菜单打开时显示实时数据
- 使用 Timer 或 publisher 机制
- 保持 @MainActor 并发安全

## 交付物

1. **Sources/iMacStatus/MenuBar/MenuBuilder.swift**
   - 菜单构建工具类
   - 统一的菜单结构生成

2. **Sources/iMacStatus/Utils/SystemActions.swift**
   - 系统操作工具类
   - 打开活动监视器、刷新数据等功能

3. **更新所有 StatusBarItem 子类**
   - CPUStatusBarItem.swift
   - MemoryStatusBarItem.swift
   - NetworkStatusBarItem.swift
   - DiskStatusBarItem.swift

## 菜单结构示例（以 CPU 为例）

```
⚙️ CPU: 45.2%
-------------------
核心数: 8
用户: 30.1%
系统: 15.1%
空闲: 54.8%
-------------------
打开活动监视器
刷新
-------------------
设置...
关于
-------------------
退出 iMacStatus
```

## 技术细节

### MenuBuilder 示例
```swift
@MainActor
class MenuBuilder {
    static func buildCPUMenu(metrics: CPUMetrics) -> NSMenu {
        let menu = NSMenu()
        // 添加动态数据项
        // 添加操作项
        return menu
    }
}
```

### SystemActions 示例
```swift
@MainActor
class SystemActions {
    static func openActivityMonitor() {
        NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app"))
    }
}
```

## 验证标准

1. ✅ 右键点击任意状态栏图标显示丰富菜单
2. ✅ 菜单项实时更新（如 CPU 百分比变化）
3. ✅ "打开活动监视器"能启动 Activity Monitor.app
4. ✅ "刷新"能立即触发数据更新
5. ✅ "退出"能正常关闭应用
6. ✅ 编译无错误，无 Swift 6 并发警告

## 注意事项

- "设置"和"关于"菜单项暂时显示 alert，等 Task 4 完成后连接真实窗口
- 保持当前的 StatusBarItem 架构，只增强菜单部分
- 如果 Task 1 完成了 Popover，确保右键菜单不影响左键 Popover
- 遵循 Swift 6 并发安全规范
