# Task 2: 历史数据存储与图表引擎

## 目标
实现历史数据缓冲和 SwiftUI Charts 实时图表，为 Popover 提供可视化支持。

## 前置依赖
- ✅ Task 1 完成（Popover 框架已建立）

## 具体要求

### 1. 历史数据环形缓冲区
- 实现通用的历史数据缓冲类
- 支持固定大小的滑动窗口（如最近 60 个数据点）
- 线程安全，支持并发读写
- 自动时间戳管理

### 2. 集成 SwiftUI Charts
- 使用 macOS 13+ 的原生 SwiftUI Charts 框架
- 实现实时更新的线性图表
- 支持多条数据系列（不同颜色）
- 平滑动画过渡

### 3. 为各监控项创建图表视图
- CPU 图表：显示总体使用率、用户态、系统态
- 内存图表：显示已用内存、可用内存
- 网络图表：显示上传/下载速度
- 磁盘图表（可选）：显示可用空间趋势

### 4. 集成到 Popover
- 将图表嵌入到 Task 1 创建的 PopoverView
- 实现数据自动刷新机制
- 优化图表性能

## 交付物

### 1. Sources/iMacStatus/Models/HistoryBuffer.swift
```swift
/// 通用环形缓冲区，存储历史数据点
class HistoryBuffer<T> {
    struct DataPoint {
        let timestamp: Date
        let value: T
    }
    
    private var buffer: [DataPoint]
    private let maxSize: Int
    
    func append(_ value: T)
    func getRecent(_ count: Int) -> [DataPoint]
    func clear()
}
```

### 2. Sources/iMacStatus/Views/Charts/LineChartView.swift
通用线性图表组件（可复用）

### 3. Sources/iMacStatus/Views/Charts/CPUChartView.swift
CPU 专用图表，显示多条线（总体/用户/系统）

### 4. Sources/iMacStatus/Views/Charts/MemoryChartView.swift
内存图表

### 5. Sources/iMacStatus/Views/Charts/NetworkChartView.swift
网络图表（上传/下载双线）

### 6. 更新 Monitors 支持历史数据
- 修改 CPUMonitor.swift 添加 `history: HistoryBuffer<CPUMetrics>`
- 修改 MemoryMonitor.swift 添加历史支持
- 修改 NetworkMonitor.swift 添加历史支持

### 7. 更新 PopoverView.swift
集成图表到 Popover 界面

## 技术细节

### HistoryBuffer 示例
```swift
@MainActor
class HistoryBuffer<T: Sendable>: ObservableObject {
    struct DataPoint: Identifiable {
        let id = UUID()
        let timestamp: Date
        let value: T
    }
    
    @Published private(set) var dataPoints: [DataPoint] = []
    private let maxSize: Int
    
    init(maxSize: Int = 60) {
        self.maxSize = maxSize
    }
    
    func append(_ value: T) {
        let point = DataPoint(timestamp: Date(), value: value)
        dataPoints.append(point)
        if dataPoints.count > maxSize {
            dataPoints.removeFirst()
        }
    }
}
```

### SwiftUI Charts 示例
```swift
import Charts
import SwiftUI

struct CPUChartView: View {
    @ObservedObject var history: HistoryBuffer<CPUMetrics>
    
    var body: some View {
        Chart {
            ForEach(history.dataPoints) { point in
                LineMark(
                    x: .value("Time", point.timestamp),
                    y: .value("Usage", point.value.usage)
                )
                .foregroundStyle(.blue)
            }
        }
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(position: .leading)
        }
        .frame(height: 100)
    }
}
```

### Monitor 集成示例
```swift
final class CPUMonitor: ObservableObject {
    @Published var currentMetrics: CPUMetrics
    @Published var history = HistoryBuffer<CPUMetrics>(maxSize: 60)
    
    func getCurrentMetrics() -> CPUMetrics {
        let metrics = // ... 计算逻辑
        history.append(metrics)
        return metrics
    }
}
```

## 验证标准

1. ✅ 编译无错误，无 Swift 6 并发警告
2. ✅ 运行 `swift run`，点击状态栏图标
3. ✅ Popover 显示实时更新的图表
4. ✅ 图表显示最近 60 秒的数据
5. ✅ CPU 图表有多条线（总体/用户/系统）
6. ✅ 网络图表有上传/下载两条线
7. ✅ 图表有平滑动画，不卡顿
8. ✅ 数据点随时间滚动更新

## 性能要求

- 图表刷新不应导致 CPU 使用率明显上升
- 内存占用控制在合理范围（历史数据 < 1MB）
- UI 渲染保持 60 FPS

## 注意事项

- 使用 `@MainActor` 确保线程安全
- HistoryBuffer 的 `maxSize` 应可配置（后续 Task 4 设置面板会用到）
- 图表颜色使用系统颜色，支持深色模式
- 保持代码简洁，遵循现有项目风格
- 参考 iStat Menus 的图表样式（简洁、清晰）

## 参考资源

- SwiftUI Charts 文档：https://developer.apple.com/documentation/charts
- 项目路径：`/Users/tkds/orca/workspaces/iMacStaus/iStat交互复刻`
- Task 1 交付的 Popover 框架
