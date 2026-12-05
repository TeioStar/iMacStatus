# Task 5: 详细系统信息

## 目标
增强系统监控能力，提供详细的系统信息：进程监控、每核心 CPU 使用率、分类内存信息、多接口网络统计。

## 前置依赖
- ✅ Task 2 完成（图表框架已建立，可用于展示详细数据）
- ✅ Task 1 完成（Popover 框架已建立）

## 具体要求

### 1. 进程监控
- 获取 Top CPU 进程（前 10 名）
- 获取 Top 内存进程（前 10 名）
- 显示进程名、PID、使用率

### 2. 每核心 CPU 使用率
- 分别显示每个 CPU 核心的使用率
- 支持大小核区分（P-core / E-core）
- 在 Popover 中以列表或小型图表展示

### 3. 分类内存信息
- App Memory（应用内存）
- Wired Memory（联动内存）
- Compressed（压缩内存）
- Cached Files（缓存文件）
- Free（空闲）
- Swap Used（交换区使用）

### 4. 多接口网络统计
- 显示所有活跃网络接口（en0, en1, utun0 等）
- 每个接口的上传/下载速度
- 总流量统计

### 5. 多磁盘详细信息
- 显示所有挂载的磁盘
- 每个磁盘的容量、已用、可用
- 磁盘 I/O 速度（如果可实现）

## 交付物

### 1. Sources/iMacStatus/Monitors/ProcessMonitor.swift
```swift
struct ProcessInfo: Identifiable {
    let id = UUID()
    let pid: Int32
    let name: String
    let cpuUsage: Double
    let memoryUsage: UInt64
}

@MainActor
class ProcessMonitor: ObservableObject {
    @Published var topCPUProcesses: [ProcessInfo] = []
    @Published var topMemoryProcesses: [ProcessInfo] = []
    
    func updateProcessList()
}
```

### 2. 更新 Sources/iMacStatus/Monitors/CPUMonitor.swift
添加每核心 CPU 数据：
```swift
struct PerCoreMetrics {
    let coreIndex: Int
    let usage: Double
    let type: CoreType // .performance / .efficiency
}

struct CPUMetrics {
    // ... 现有字段
    let perCoreMetrics: [PerCoreMetrics]
}
```

### 3. 更新 Sources/iMacStatus/Monitors/MemoryMonitor.swift
增强内存分类：
```swift
struct MemoryMetrics {
    // ... 现有字段
    let appMemory: UInt64      // active + wired
    let cachedFiles: UInt64    // inactive
    
    var categories: [(name: String, bytes: UInt64)] {
        [
            ("App Memory", appMemory),
            ("Wired", wired),
            ("Compressed", compressed),
            ("Cached", cachedFiles),
            ("Free", free)
        ]
    }
}
```

### 4. 更新 Sources/iMacStatus/Monitors/NetworkMonitor.swift
支持多接口：
```swift
struct NetworkInterfaceMetrics {
    let name: String
    let uploadSpeed: UInt64
    let downloadSpeed: UInt64
    let totalUploaded: UInt64
    let totalDownloaded: UInt64
}

@MainActor
class NetworkMonitor: ObservableObject {
    @Published var allInterfaces: [NetworkInterfaceMetrics] = []
    @Published var primaryInterface: NetworkInterfaceMetrics?
}
```

### 5. 更新 Sources/iMacStatus/Monitors/DiskMonitor.swift
显示所有磁盘：
```swift
struct DiskMetrics {
    let name: String
    let mountPoint: String
    let total: UInt64
    let used: UInt64
    let available: UInt64
    let readSpeed: UInt64?   // 可选，IOKit 实现较复杂
    let writeSpeed: UInt64?
}

@MainActor
class DiskMonitor: ObservableObject {
    @Published var allDisks: [DiskMetrics] = []
}
```

### 6. 新增 Popover 详细视图
- Sources/iMacStatus/Views/DetailedViews/ProcessListView.swift
- Sources/iMacStatus/Views/DetailedViews/PerCoreView.swift
- Sources/iMacStatus/Views/DetailedViews/MemoryCategoriesView.swift
- Sources/iMacStatus/Views/DetailedViews/NetworkInterfacesView.swift
- Sources/iMacStatus/Views/DetailedViews/DiskListView.swift

### 7. 更新 PopoverView.swift
集成详细视图到 Popover

## 技术细节

### 进程监控（使用 libproc）
```swift
import Darwin

func getTopCPUProcesses(limit: Int = 10) -> [ProcessInfo] {
    var pidList = [pid_t](repeating: 0, count: 1024)
    let pidCount = proc_listallpids(&pidList, Int32(pidList.count * MemoryLayout<pid_t>.size))
    
    var processes: [ProcessInfo] = []
    for i in 0..<Int(pidCount) {
        let pid = pidList[i]
        // 使用 proc_pidinfo 获取进程信息
        // 使用 proc_pidpath 获取进程名
        // ...
    }
    
    return processes.sorted { $0.cpuUsage > $1.cpuUsage }.prefix(limit).map { $0 }
}
```

### 每核心 CPU（扩展现有逻辑）
```swift
func getPerCoreMetrics() -> [PerCoreMetrics] {
    var cpuInfo = processor_info_array_t(bitPattern: 0)
    var numCPUInfo: mach_msg_type_number_t = 0
    var numCPUs: natural_t = 0
    
    // ... host_processor_info 调用
    
    var perCore: [PerCoreMetrics] = []
    for i in 0..<Int(numCPUs) {
        let offset = Int(CPU_STATE_MAX) * i
        let user = cpuInfo[offset + Int(CPU_STATE_USER)]
        let system = cpuInfo[offset + Int(CPU_STATE_SYSTEM)]
        let idle = cpuInfo[offset + Int(CPU_STATE_IDLE)]
        let nice = cpuInfo[offset + Int(CPU_STATE_NICE)]
        
        // 计算每个核心使用率
        // ...
    }
    
    return perCore
}
```

### Popover 详细视图示例
```swift
struct ProcessListView: View {
    @ObservedObject var monitor: ProcessMonitor
    
    var body: some View {
        VStack(alignment: .leading) {
            Text("Top CPU 进程").font(.headline)
            
            ForEach(monitor.topCPUProcesses.prefix(5)) { process in
                HStack {
                    Text(process.name)
                        .lineLimit(1)
                    Spacer()
                    Text("\(process.cpuUsage, specifier: "%.1f")%")
                        .foregroundColor(.secondary)
                }
                .font(.caption)
            }
        }
        .padding(.vertical, 4)
    }
}
```

## 验证标准

1. ✅ Popover 显示 Top 10 CPU 进程
2. ✅ 显示每个 CPU 核心的使用率
3. ✅ 内存按类别显示（App/Wired/Compressed/Cached/Free）
4. ✅ 显示所有活跃网络接口及其速度
5. ✅ 显示所有挂载磁盘的容量信息
6. ✅ 数据实时更新
7. ✅ 编译无错误，无 Swift 6 并发警告
8. ✅ UI 布局美观，不拥挤

## 性能要求

- 进程列表查询不超过 100ms
- 每核心 CPU 计算开销 < 现有总体 CPU 计算的 2倍
- UI 渲染流畅，无卡顿

## 注意事项

- 进程监控需要使用 libproc，可能需要沙盒权限
- 大小核区分在 Apple Silicon 上更准确，Intel Mac 可能无法区分
- 磁盘 I/O 速度已实现：`DiskMonitor` 通过 IOKit `IOBlockStorageDriver` 汇总累计读写字节，
  `DiskListView` 按采样差值展示读取/写入速度。
- 进程名获取可能失败（权限问题），需要错误处理
- 内存分类计算参考 Activity Monitor 的逻辑
- 网络接口名称（en0, en1 等）直接显示即可，无需翻译

## 可选增强

- 进程图标显示
- 点击进程名可跳转到 Activity Monitor
- 进程 CPU/内存使用率变化趋势
- 大小核的可视化区分（不同颜色）

## 参考资源

- 项目路径：`/Users/tkds/orca/workspaces/iMacStaus/iStat交互复刻`
- libproc 参考：https://opensource.apple.com/source/xnu/xnu-2782.1.97/libsyscall/wrappers/libproc/libproc.h
- Activity Monitor 源码参考（开源替代品如 Stats）
