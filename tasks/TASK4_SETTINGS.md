# Task 4: 设置面板与持久化

## 目标
创建 SwiftUI 设置窗口，实现用户偏好配置和持久化存储。

## 前置依赖
- 无（独立任务，可与其他任务并行）

## 具体要求

### 1. 设置窗口（SwiftUI）
- 创建独立的设置窗口应用
- 使用 SwiftUI 实现现代化 UI
- 分标签页组织设置项
- 支持实时预览效果

### 2. 配置项
**常规设置**
- 刷新间隔：CPU/内存（1-10秒，默认2秒）、网络（0.5-5秒，默认1秒）、磁盘（1-10秒，默认3秒）
- 开机自启动

**显示设置**
- 状态栏图标样式：Emoji / SF Symbols
- 显示格式：百分比精度（0/1/2位小数）
- 单位选择：KB/MB/GB 自动 / 固定单位

**图表设置**
- 历史数据长度：30/60/120/300 秒
- 图表颜色主题（后续扩展）

### 3. 持久化存储
- 使用 UserDefaults 存储配置
- 实现 Settings 单例管理类
- 支持配置热更新（无需重启应用）

### 4. 开机自启动
- 使用 ServiceManagement 框架
- 添加到登录项（Login Items）

## 交付物

### 1. Sources/iMacStatus/Models/Settings.swift
```swift
@MainActor
class Settings: ObservableObject {
    static let shared = Settings()
    
    @Published var cpuRefreshInterval: TimeInterval
    @Published var memoryRefreshInterval: TimeInterval
    @Published var networkRefreshInterval: TimeInterval
    @Published var diskRefreshInterval: TimeInterval
    
    @Published var launchAtLogin: Bool
    @Published var iconStyle: IconStyle
    @Published var decimalPlaces: Int
    
    @Published var historyDataPoints: Int
    
    enum IconStyle: String, CaseIterable {
        case emoji = "Emoji"
        case sfSymbols = "SF Symbols"
    }
    
    private init() {
        // 从 UserDefaults 加载
    }
    
    func save() {
        // 保存到 UserDefaults
    }
}
```

### 2. Sources/iMacStatus/Views/SettingsView.swift
主设置窗口（SwiftUI TabView）

### 3. Sources/iMacStatus/Views/Settings/GeneralSettingsView.swift
常规设置标签页

### 4. Sources/iMacStatus/Views/Settings/DisplaySettingsView.swift
显示设置标签页

### 5. Sources/iMacStatus/Views/Settings/ChartSettingsView.swift
图表设置标签页

### 6. Sources/iMacStatus/Utils/LaunchAtLogin.swift
开机自启动管理

### 7. 更新 AppDelegate.swift
- 添加打开设置窗口的方法
- 集成 Settings.shared

### 8. 更新 Monitors
- 使用 Settings.shared 的刷新间隔
- 支持动态更改间隔

## 技术细节

### Settings 持久化示例
```swift
@MainActor
class Settings: ObservableObject {
    static let shared = Settings()
    
    @AppStorage("cpuRefreshInterval") var cpuRefreshInterval: TimeInterval = 2.0
    @AppStorage("launchAtLogin") var launchAtLogin: Bool = false
    @AppStorage("iconStyle") private var iconStyleRaw: String = IconStyle.emoji.rawValue
    
    var iconStyle: IconStyle {
        get { IconStyle(rawValue: iconStyleRaw) ?? .emoji }
        set { iconStyleRaw = newValue.rawValue }
    }
    
    private init() {}
}
```

### 设置窗口示例
```swift
import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings = Settings.shared
    
    var body: some View {
        TabView {
            GeneralSettingsView()
                .tabItem {
                    Label("通用", systemImage: "gearshape")
                }
            
            DisplaySettingsView()
                .tabItem {
                    Label("显示", systemImage: "textformat")
                }
            
            ChartSettingsView()
                .tabItem {
                    Label("图表", systemImage: "chart.line.uptrend.xyaxis")
                }
        }
        .frame(width: 500, height: 400)
    }
}

struct GeneralSettingsView: View {
    @ObservedObject var settings = Settings.shared
    
    var body: some View {
        Form {
            Section("刷新间隔") {
                LabeledContent("CPU / 内存:") {
                    Slider(value: $settings.cpuRefreshInterval, in: 1...10, step: 0.5)
                    Text("\(settings.cpuRefreshInterval, specifier: "%.1f")s")
                }
                // ...
            }
            
            Section("启动") {
                Toggle("开机时自动启动", isOn: $settings.launchAtLogin)
                    .onChange(of: settings.launchAtLogin) { _, newValue in
                        LaunchAtLogin.setEnabled(newValue)
                    }
            }
        }
        .padding()
    }
}
```

### 开机自启动示例
```swift
import ServiceManagement

@MainActor
class LaunchAtLogin {
    static func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            print("Failed to \(enabled ? "enable" : "disable") launch at login: \(error)")
        }
    }
    
    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }
}
```

### Monitor 动态刷新间隔
```swift
final class CPUStatusBarItem: StatusBarItem {
    private var timer: Timer?
    
    private func startMonitoring() {
        updateTimer()
        
        // 监听设置变化
        NotificationCenter.default.addObserver(
            forName: .settingsDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.updateTimer()
        }
    }
    
    private func updateTimer() {
        timer?.invalidate()
        let interval = Settings.shared.cpuRefreshInterval
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.updateDisplay()
        }
    }
}
```

## 验证标准

1. ✅ 从菜单点击"设置..."打开设置窗口
2. ✅ 设置窗口显示所有配置项
3. ✅ 更改刷新间隔后立即生效（观察状态栏更新频率）
4. ✅ 更改图标样式后状态栏图标切换（Emoji ↔ SF Symbols）
5. ✅ 开机自启动开关工作正常
6. ✅ 重启应用后设置保留
7. ✅ 编译无错误，无 Swift 6 并发警告

## UI 设计参考

- 使用 macOS 标准的 Form / LabeledContent 布局
- 分组清晰，标签对齐
- 使用 Slider 控制数值范围
- Toggle 开关使用标准样式
- 窗口大小固定（500x400）

## 注意事项

- ServiceManagement 需要正确的 App Bundle ID
- 开机自启动在 Debug 构建时可能不工作，需要 Release 构建
- Settings.shared 应在 AppDelegate 初始化时就创建
- 刷新间隔更改时需要通知所有 StatusBarItem 重建 Timer
- 使用 @AppStorage 自动同步 UserDefaults
- 保持线程安全，所有 UI 操作在 @MainActor

## 参考资源

- 项目路径：`/Users/tkds/orca/workspaces/iMacStaus/iStat交互复刻`
- ServiceManagement 文档：https://developer.apple.com/documentation/servicemanagement
- SwiftUI Form 文档：https://developer.apple.com/documentation/swiftui/form
