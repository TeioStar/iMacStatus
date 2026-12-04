# Task 6: 视觉美化与动画

## 目标
提升应用视觉效果，实现 iStat Menus 风格的精美 UI 和流畅动画。

## 前置依赖
- ✅ Task 1 完成（Popover 框架）
- 建议 Task 2/3/5 也完成后再做（有更多内容可美化）

## 具体要求

### 1. 状态栏图标升级
- 从 Emoji 切换到 SF Symbols
- 支持动态颜色（使用率高时变色）
- 图标根据数据变化（如 CPU 使用率影响图标颜色）

### 2. 动态颜色方案
- CPU > 80%: 红色
- CPU 60-80%: 橙色
- CPU < 60%: 蓝色/绿色
- 内存、网络类似的分级颜色
- 支持深色模式

### 3. Popover 视觉增强
- 添加背景渐变或毛玻璃效果
- 卡片式布局（圆角、阴影）
- 分隔线和间距优化
- 统一的颜色方案

### 4. 动画效果
- Popover 淡入淡出动画
- 图表数据点平滑过渡
- 数字变化的动画（如 CPU% 从 45% 变为 50% 时平滑过渡）
- 加载状态动画

### 5. 图表美化
- 渐变填充（从顶部到底部透明度渐变）
- 平滑曲线（使用 .interpolationMethod(.catmullRom)）
- 网格线样式优化
- 图例显示

## 交付物

### 1. Sources/iMacStatus/Utils/ColorScheme.swift
```swift
@MainActor
struct AppColorScheme {
    static func cpuColor(usage: Double) -> Color {
        switch usage {
        case 0..<60: return .blue
        case 60..<80: return .orange
        default: return .red
        }
    }
    
    static func memoryColor(percentage: Double) -> Color {
        // 类似逻辑
    }
    
    static var gradientBackground: LinearGradient {
        LinearGradient(
            colors: [Color.blue.opacity(0.3), Color.purple.opacity(0.1)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}
```

### 2. Sources/iMacStatus/Utils/IconProvider.swift
SF Symbols 图标管理：
```swift
@MainActor
struct IconProvider {
    enum IconStyle {
        case emoji
        case sfSymbol
    }
    
    static func cpuIcon(style: IconStyle, usage: Double) -> String {
        switch style {
        case .emoji:
            return "⚙️"
        case .sfSymbol:
            return usage > 80 ? "cpu.fill" : "cpu"
        }
    }
    
    static func cpuColor(usage: Double) -> NSColor {
        // 返回 NSColor 用于状态栏
    }
}
```

### 3. 更新所有 StatusBarItem 子类
- 使用 SF Symbols 图标
- 应用动态颜色
- 添加图标+文本组合显示

### 4. 更新 PopoverView.swift
应用视觉增强：
```swift
struct CPUPopoverView: View {
    var body: some View {
        VStack(spacing: 16) {
            // 顶部标题栏（带渐变背景）
            HStack {
                Image(systemName: "cpu")
                    .foregroundColor(.blue)
                Text("CPU")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
            }
            .padding()
            .background(AppColorScheme.gradientBackground)
            
            // 内容区域（卡片式）
            VStack(spacing: 12) {
                // 图表
                // 详细信息
            }
            .padding()
            .background(Color.secondary.opacity(0.1))
            .cornerRadius(12)
            .padding(.horizontal)
        }
        .frame(width: 320)
    }
}
```

### 5. 增强 Chart 视图
- 添加渐变填充
- 平滑曲线插值
- 优化轴标签

```swift
Chart {
    ForEach(history.dataPoints) { point in
        LineMark(
            x: .value("Time", point.timestamp),
            y: .value("Usage", point.value)
        )
        .foregroundStyle(.blue)
        .interpolationMethod(.catmullRom) // 平滑曲线
        
        AreaMark(
            x: .value("Time", point.timestamp),
            y: .value("Usage", point.value)
        )
        .foregroundStyle(
            LinearGradient(
                colors: [.blue.opacity(0.3), .blue.opacity(0.0)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .interpolationMethod(.catmullRom)
    }
}
```

### 6. 添加动画
- Popover 显示/隐藏动画
- 数字变化动画（使用 AnimatableModifier）

```swift
struct AnimatedNumber: View {
    let value: Double
    @State private var displayValue: Double = 0
    
    var body: some View {
        Text("\(displayValue, specifier: "%.1f")%")
            .onChange(of: value) { oldValue, newValue in
                withAnimation(.easeInOut(duration: 0.3)) {
                    displayValue = newValue
                }
            }
            .onAppear {
                displayValue = value
            }
    }
}
```

## 技术细节

### 状态栏图标动态颜色
```swift
@MainActor
final class CPUStatusBarItem: StatusBarItem {
    private func updateDisplay() {
        let metrics = monitor.getCurrentMetrics()
        let usage = metrics.usage
        
        // SF Symbols 图标
        let icon = IconProvider.cpuIcon(style: .sfSymbol, usage: usage)
        let color = IconProvider.cpuColor(usage: usage)
        
        // 创建 attributed string
        let iconAttachment = NSTextAttachment()
        let symbolConfig = NSImage.SymbolConfiguration(pointSize: 14, weight: .regular)
        iconAttachment.image = NSImage(systemSymbolName: icon, accessibilityDescription: nil)?
            .withSymbolConfiguration(symbolConfig)
        iconAttachment.image = iconAttachment.image?.tinted(with: color)
        
        let iconString = NSAttributedString(attachment: iconAttachment)
        let textString = NSAttributedString(
            string: String(format: " %.1f%%", usage),
            attributes: [.foregroundColor: color]
        )
        
        let combined = NSMutableAttributedString()
        combined.append(iconString)
        combined.append(textString)
        
        button.attributedTitle = combined
    }
}

extension NSImage {
    func tinted(with color: NSColor) -> NSImage {
        let image = self.copy() as! NSImage
        image.lockFocus()
        color.set()
        let rect = NSRect(origin: .zero, size: image.size)
        rect.fill(using: .sourceAtop)
        image.unlockFocus()
        return image
    }
}
```

### Popover 动画
```swift
func showPopover() {
    popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    
    // 添加淡入动画
    if let contentView = popover.contentViewController?.view {
        contentView.alphaValue = 0
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.2
            contentView.animator().alphaValue = 1
        }
    }
}
```

## 验证标准

1. ✅ 状态栏图标使用 SF Symbols
2. ✅ CPU 使用率超过 80% 时图标变红
3. ✅ Popover 有淡入淡出动画
4. ✅ 图表有渐变填充和平滑曲线
5. ✅ 数字变化有动画效果
6. ✅ 深色模式下所有颜色正常显示
7. ✅ 整体视觉风格统一、美观
8. ✅ 动画流畅，无卡顿
9. ✅ 编译无错误，无警告

## UI 设计原则

- **简洁**: 不过度装饰，保持信息清晰
- **一致**: 所有模块使用统一的颜色、字体、间距
- **响应**: 动画快速但不突兀（0.2-0.3秒）
- **可访问**: 颜色对比度足够，支持深色模式
- **性能**: 动画不影响性能

## 颜色方案建议

### 亮色模式
- 主色调: 蓝色 (#007AFF)
- 警告: 橙色 (#FF9500)
- 危险: 红色 (#FF3B30)
- 成功: 绿色 (#34C759)
- 背景: 白色/浅灰

### 深色模式
- 主色调: 亮蓝 (#0A84FF)
- 警告: 亮橙 (#FF9F0A)
- 危险: 亮红 (#FF453A)
- 成功: 亮绿 (#32D74B)
- 背景: 深灰/黑色

## 注意事项

- SF Symbols 需要 macOS 11+，项目已设定 macOS 13+，可放心使用
- NSImage tinting 需要正确的图像渲染模式
- 动画不要过度使用，避免分散注意力
- 深色模式测试：System Preferences > General > Appearance
- 状态栏图标大小限制，不要过大
- 动态颜色需要考虑色盲用户，可选择性添加图标变化
- AnimatableModifier 用于复杂动画

## 可选增强

- 鼠标悬停效果（高亮、tooltip）
- 图表交互（点击显示具体数值）
- 自定义颜色主题选择（在 Task 4 设置中）
- 音效反馈（警告时）

## 参考资源

- 项目路径：`/Users/tkds/orca/workspaces/iMacStaus/iStat交互复刻`
- SF Symbols App：https://developer.apple.com/sf-symbols/
- SwiftUI 动画：https://developer.apple.com/documentation/swiftui/animation
- Human Interface Guidelines - macOS：https://developer.apple.com/design/human-interface-guidelines/macos
