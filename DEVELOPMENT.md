# iMacStatus 开发文档

## 当前基线与验证入口

当前收尾分支基于 `641f430`（v1.1.0）。工作区使用 Swift Package Manager，不需要
额外依赖。

推荐测试命令：

```bash
./scripts/test.sh
```

`scripts/test.sh` 会通过 `xcrun --find swift` 找到当前工具链，并显式加载
`lib/swift/host/plugins/testing/libTestingMacros.dylib` 后执行 `swift test`。这样可以绕开
部分机器上 Swift Testing 插件自动发现失败的问题。当前机器在 2026-12-05 实测：

- `./scripts/test.sh`：14/14 通过。
- `swift test`：14/14 通过；本次没有复现 TestingMacros 插件路径失败。
- `swift build -c release`：通过。构建时如出现
  `/Library/Developer/CommandLineTools/Developer/usr/lib` 或
  `/Library/Developer/CommandLineTools/Developer/Library/Frameworks` 不存在的 `ld`
  搜索路径警告，这是本机工具链环境警告，不是项目新增警告。

真机 GUI、性能和长时间运行验收记录在 DELIVERY_REPORT.md；该报告区分了代码证据、
实际桌面观察和因 Accessibility 权限无法观察的项目。

## 架构设计

### 整体架构

```
┌─────────────────────────────────────────┐
│          NSApplication                   │
│         (菜单栏应用)                      │
└─────────────────┬───────────────────────┘
                  │
         ┌────────▼─────────┐
         │   AppDelegate    │
         │  (应用生命周期)   │
         └────────┬─────────┘
                  │
      ┌───────────┼───────────┬───────────┐
      │           │           │           │
┌─────▼─────┐ ┌──▼───┐ ┌─────▼─────┐ ┌───▼────┐
│  CPU Item │ │ MEM  │ │  Network  │ │  Disk  │
│           │ │ Item │ │   Item    │ │  Item  │
└─────┬─────┘ └──┬───┘ └─────┬─────┘ └───┬────┘
      │          │            │            │
┌─────▼─────┐ ┌──▼───┐ ┌─────▼─────┐ ┌───▼────┐
│    CPU    │ │ Mem  │ │  Network  │ │  Disk  │
│  Monitor  │ │Monitor│ │  Monitor  │ │ Monitor│
└───────────┘ └──────┘ └───────────┘ └────────┘
      │          │            │            │
      └──────────┴────────────┴────────────┘
                 │
         ┌───────▼────────┐
         │  Darwin/IOKit  │
         │   System APIs  │
         └────────────────┘
```

### 核心模块

#### 1. 数据模型层 (`Models/`)

**SystemMetrics.swift** - 定义系统指标数据结构:
- `CPUMetrics`: CPU 使用率、核心数等
- `MemoryMetrics`: 内存使用、交换区等
- `NetworkMetrics`: 网络速度、流量统计
- `DiskMetrics`: 磁盘容量、读写速度

#### 2. 监控层 (`Monitors/`)

每个 Monitor 负责从系统 API 采集数据:

**CPUMonitor**
- API: `host_processor_info()` 
- 原理: 读取所有 CPU 核心的 `CPU_STATE_USER/SYSTEM/IDLE/NICE` 计数器
- 计算: 两次采样的差值除以总时间差 = 使用率
- 刷新: 需要至少两次采样才能得出准确数据

**MemoryMonitor**
- API: `host_statistics64(HOST_VM_INFO64)`
- 数据: `active/inactive/wired/compressed/free_count`
- 单位转换: `count * pageSize` (ARM64 = 16KB)
- Swap: 使用 `sysctl vm.swapusage`

**NetworkMonitor**
- API: Darwin `sysctl` 获取 `ifmibdata.if_data64` 网络接口统计
- 主接口: 通过 `SCDynamicStore` 获取 `PrimaryInterface`
- 速度计算: `(当前字节数 - 上次字节数) / 时间差`
- 注意: `ifi_ibytes/ifi_obytes` 是 64 位累计值;命名 MIB 不可用时回退到数值 MIB

**DiskMonitor**
- API: `FileManager.mountedVolumeURLs()`
- 资源: `.volumeTotalCapacity` 和 `.volumeAvailableCapacity`
- I/O: IOKit `IOBlockStorageDriver` 的 `Statistics` 字典
- 统计项: `Bytes (Read)` / `Bytes (Write)` 累计值
- 过滤: 排除 Time Machine、隐藏卷、网络卷

#### 3. 状态栏层 (`MenuBar/`)

**StatusBarItem (基类)**
```swift
class StatusBarItem {
    let statusItem: NSStatusItem  // 系统状态栏项
    private let button: NSStatusBarButton
    
    func updateTitle(_ title: String)  // 更新显示文本
    func setMenu(_ menu: NSMenu)       // 设置右键菜单
}
```

**具体实现 (CPU/Memory/Network/Disk)**
- 创建 Monitor 实例
- 启动 Timer 定时刷新
- 格式化数据并更新显示
- 处理菜单交互

#### 4. 工具层 (`Utils/`)

**Formatters.swift**
- `formatBytes()`: 字节转 KB/MB/GB
- `formatSpeed()`: 速度格式化
- `formatPercentage()`: 百分比格式化

#### 5. 详情与设置视图 (`Views/`)

- `PopoverView.swift`: CPU、内存、网络、磁盘和功耗详情
- `Views/Charts/`: 最近 60 秒的 Swift Charts 图表
- `Views/DetailedViews/`: 每核心 CPU、内存分类、多接口网络、磁盘卷和 Top 10 进程
- `Views/Settings/`: 通用、显示和图表设置

`DiskListView` 当前直接显示每个本地可浏览磁盘卷的读取和写入速度；速度由
`DiskMonitor` 读取 `IOBlockStorageDriver` 的累计字节数并按采样间隔计算。

## 技术细节

### Swift 6 并发模型

项目使用 Swift 6,启用了严格并发检查:
- `@MainActor`: UI 相关代码必须在主线程
- `Sendable`: 跨并发域传递的类型必须线程安全
- Timer 闭包自动是 `@Sendable`

当前的编译警告可通过以下方式解决:
```swift
@MainActor
final class StatusBarItem {
    // UI 代码自动在主线程
}
```

### macOS 系统 API

#### Mach API (CPU)
```c
host_processor_info(
    mach_host_self(),           // 主机端口
    PROCESSOR_CPU_LOAD_INFO,    // 信息类型
    &numCPUs,                   // 输出: CPU 数量
    &cpuInfo,                   // 输出: 信息数组
    &numCPUInfo                 // 输出: 数组大小
)
```

返回的 `cpuInfo` 是 C 数组,需要用 `advanced(by:)` 和 `withMemoryRebound` 安全访问。

#### VM Statistics (Memory)
```c
host_statistics64(
    mach_host_self(),
    HOST_VM_INFO64,
    &stats,                     // vm_statistics64
    &count
)
```

页面大小在 Apple Silicon 上固定为 16KB (Intel 为 4KB)。

#### Network Interfaces
```swift
var data = ifmibdata()
var size = MemoryLayout<ifmibdata>.size
// sysctl / sysctlbyname 读取后使用 data.ifmd_data.ifi_ibytes/ifi_obytes
```

### 状态栏应用模式

```swift
app.setActivationPolicy(.accessory)
```

三种策略:
- `.regular`: 普通应用 (有 Dock 图标)
- `.accessory`: 状态栏应用 (无 Dock,但有菜单栏图标)
- `.prohibited`: 后台服务 (完全不可见)

### Timer 最佳实践

```swift
timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
    self?.updateDisplay()
}
timer?.tolerance = 0.1  // 允许 ±0.1s 的漂移,节省电量
```

## 性能优化

### 1. 采样频率
- CPU/内存: 2 秒 (平衡精度和开销)
- 网络: 1 秒 (需要更高频率计算速度)
- 磁盘: 3 秒 (变化较慢)

### 2. 内存管理
- 使用 `vm_deallocate()` 释放 Mach API 返回的内存
- Monitor 使用 `final class` 避免动态派发
- 使用 `[weak self]` 避免循环引用

### 3. 二进制大小
Release 构建优化:
- 链接时优化 (LTO)
- Dead code stripping
- 最终大小: ~136KB

## 稳定测试脚本

不要把并发执行的多个 SwiftPM 命令当作测试入口。使用下面的单一命令可复现测试：

```bash
./scripts/test.sh
```

脚本会在 TestingMacros 插件缺失时明确失败并打印插件路径，而不是静默跳过测试。
普通 `swift test` 是否可用取决于当前 Swift 工具链；在本机 2026-12-05 已实测通过
14/14。

## 交付前检查

```bash
swift build -c release
./scripts/test.sh
git diff --check
git status --short --branch
```

Release 构建的警告应只包含本机 CommandLineTools 的已知 `ld` 搜索路径警告；新增的
Swift 编译警告应先修复再提交。

## 扩展开发

### 添加新监控项

1. 创建数据模型 (`Models/SystemMetrics.swift`)
```swift
struct BatteryMetrics {
    let level: Double
    let isCharging: Bool
    let timeRemaining: TimeInterval
}
```

2. 实现 Monitor (`Monitors/BatteryMonitor.swift`)
```swift
final class BatteryMonitor {
    func getCurrentMetrics() -> BatteryMetrics {
        // 使用 IOKit IOPowerSources
    }
}
```

3. 创建状态栏项 (`MenuBar/BatteryStatusBarItem.swift`)
```swift
final class BatteryStatusBarItem: StatusBarItem {
    private let monitor = BatteryMonitor()
    // 实现 Timer 和 updateDisplay()
}
```

4. 在 AppDelegate 中注册
```swift
private var batteryItem: BatteryStatusBarItem?

func applicationDidFinishLaunching(_ notification: Notification) {
    batteryItem = BatteryStatusBarItem()
}
```

### 添加详细面板 (Popover)

```swift
import SwiftUI

struct CPUDetailView: View {
    let metrics: CPUMetrics
    
    var body: some View {
        VStack {
            Text("CPU 使用率")
            ProgressView(value: metrics.usage, total: 100)
            HStack {
                Text("用户态:").Text("\(metrics.user)%")
                Text("系统态:").Text("\(metrics.system)%")
            }
        }
        .frame(width: 300, height: 200)
        .padding()
    }
}
```

在 StatusBarItem 中:
```swift
private var popover: NSPopover?

func showPopover() {
    let popover = NSPopover()
    popover.contentViewController = NSHostingController(rootView: CPUDetailView(metrics: currentMetrics))
    popover.behavior = .transient
    popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    self.popover = popover
}
```

## 调试技巧

### 打印系统 API 返回值
```swift
print("CPU Info:", cpuInfo, "count:", numCPUInfo)
print("VM Stats:", stats)
```

### 验证数据准确性
与 Activity Monitor 和 `top` 命令对比:
```bash
# CPU
top -l 1 | grep "CPU usage"

# Memory
vm_stat

# Network
netstat -ib

# Disk
df -h
```

### 性能分析
```bash
# CPU 使用
sudo sample iMacStatus 10

# 内存泄漏
leaks --atExit -- .build/debug/iMacStatus
```

## 常见问题

### Q: 为什么 CPU 第一次读取总是 0?
A: 需要两次采样计算差值,第一次只是建立基线。

### Q: 内存使用和 Activity Monitor 不一致?
A: Activity Monitor 使用 "App Memory" 计算方式,我们显示的是实际物理内存。

### Q: 能监控 GPU 吗?
A: 需要使用 `IOKit` 的 `IOAccelerator` 框架,更复杂。

### Q: 如何支持 Intel Mac?
A: 页面大小需要动态获取 (Intel = 4KB, ARM = 16KB)。

## 参考资源

- [Apple System Programming Guide](https://developer.apple.com/library/archive/documentation/System/Conceptual/ManPages_iPhoneOS/)
- [Mach Overview](https://developer.apple.com/library/archive/documentation/Darwin/Conceptual/KernelProgramming/Mach/Mach.html)
- [NSStatusItem Documentation](https://developer.apple.com/documentation/appkit/nsstatusitem)
- [Swift Concurrency](https://docs.swift.org/swift-book/LanguageGuide/Concurrency.html)
