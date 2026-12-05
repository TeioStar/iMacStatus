# iMacStatus

一个轻量级的 macOS 系统监控应用,在状态栏显示实时系统指标。

## 功能特性

- **CPU 监控** ⚙️ - 显示 CPU 使用率百分比
- **内存监控** 🧠 - 显示已用内存大小
- **网络监控** 🌐 - 显示实时上传/下载速度
- **磁盘监控** 💾 - 显示可用磁盘空间
- **功耗监控** ⚡ - 无特权读取系统输入功耗，支持 60 秒历史与可用分项
- **稳定布局** - 网络速率采用固定宽度列，数值变化不会推动其它状态项

## 技术栈

- **Swift 6.4** - 使用原生 Swift 语言
- **AppKit** - macOS 原生 UI 框架
- **Darwin/IOKit** - 系统级 API 获取硬件指标
- **Swift Package Manager** - 构建工具

## 系统要求

- macOS 13.0 (Ventura) 或更高版本
- Apple Silicon 或 Intel 处理器

## 安装与运行

### 从源码构建

```bash
# 1. 克隆或下载项目
cd /path/to/iMacStatus

# 2. 构建项目
swift build -c release

# 3. 运行
./.build/release/iMacStatus
```

### 开发模式运行

```bash
# 构建并运行 Debug 版本
swift build
./.build/debug/iMacStatus

# 或直接运行
swift run
```

## 使用方法

1. 启动应用后,状态栏默认出现 5 个监控项（CPU/内存/网络/磁盘/功耗）
2. 点击任意图标查看详细菜单
3. 右键或选择"退出"可关闭应用
4. 应用在后台自动刷新数据:
   - CPU/内存: 每 2 秒
   - 网络: 每 1 秒
   - 磁盘: 每 3 秒

## 项目结构

```
iMacStatus/
├── Sources/iMacStatus/
│   ├── iMacStatus.swift           # 应用入口
│   ├── AppDelegate.swift          # 应用委托
│   ├── Models/
│   │   └── SystemMetrics.swift    # 数据模型
│   ├── Monitors/                  # 系统监控核心
│   │   ├── CPUMonitor.swift
│   │   ├── MemoryMonitor.swift
│   │   ├── NetworkMonitor.swift
│   │   ├── DiskMonitor.swift
│   │   └── PowerMonitor.swift
│   ├── MenuBar/                   # 状态栏组件
│   │   ├── StatusBarItem.swift
│   │   ├── CPUStatusBarItem.swift
│   │   ├── MemoryStatusBarItem.swift
│   │   ├── NetworkStatusBarItem.swift
│   │   ├── DiskStatusBarItem.swift
│   │   └── PowerStatusBarItem.swift
│   └── Utils/
│       └── Formatters.swift       # 数据格式化工具
├── Package.swift                  # SPM 配置
└── README.md
```

## 实现原理

### CPU 监控
使用 `host_processor_info()` Mach API 获取所有 CPU 核心的使用数据,计算用户态和系统态时间差值得出使用率。

### 内存监控
通过 `host_statistics64()` 获取 VM 统计信息,包括活跃、非活跃、联动和压缩内存。使用 `sysctl` 获取交换区使用情况。

### 网络监控
使用 `SystemConfiguration` 获取主网络接口,再通过 Darwin sysctl 读取 `ifmibdata.if_data64` 的累计字节数,计算实时速度。当前系统不提供命名的 per-interface MIB 时,自动回退到等价的数值 MIB 查询。

### 磁盘监控
使用 `FileManager` 的 `mountedVolumeURLs` API 获取挂载卷容量,并通过 IOKit `IOBlockStorageDriver` 统计累计读写字节数,计算读写速度。

### 功耗监控
无需 root 或辅助进程，直接读取 IOKit `AppleSmartBattery` 的 `PowerTelemetryData.SystemPowerIn`；缺失时回退到输入电压与电流。CPU/GPU/ANE/内存等分项仅在 IOReport 提供可靠通道时显示。

## 已知限制

- 网络统计仅支持主网络接口
- 页面大小假定为 16KB(Apple Silicon 标准),Intel Mac 可能需要调整

## 未来改进

- [ ] 添加详细的弹出面板(PopoverView)
- [ ] 支持自定义刷新间隔
- [ ] 添加历史数据图表
- [x] 支持磁盘 I/O 速度监控(通过 IOKit)
- [ ] 添加温度和风扇监控
- [ ] 支持自定义显示格式和颜色
- [ ] 添加设置面板
- [ ] 支持开机自启动

## 开发说明

本项目使用 Swift 6 的严格并发检查,当前版本有一些并发相关的编译警告,但不影响运行。这些警告可通过以下方式修复:

1. 将 UI 类标记为 `@MainActor`
2. 实现 `Sendable` 协议
3. 使用 `nonisolated(unsafe)` 标记非线程安全的属性

## 许可证

本项目仅供学习和个人使用。

## 致谢

灵感来源于 iStat Menus 和类似的系统监控工具。
