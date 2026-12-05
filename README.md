# iMacStatus

一个轻量级的 macOS 系统监控应用，在状态栏显示实时系统指标。当前代码基线为
v1.1.0，包含 Popover 详情面板、历史图表、动态右键菜单、设置持久化和详细系统信息。

## 功能特性

- **CPU 监控** ⚙️ - 显示 CPU 使用率百分比
- **内存监控** 🧠 - 显示已用内存大小
- **网络监控** 🌐 - 显示实时上传/下载速度
- **磁盘监控** 💾 - 显示可用磁盘空间，以及 DiskListView 中的读写速度
- **功耗监控** ⚡ - 无特权读取系统输入功耗，支持 60 秒历史与可用分项
- **稳定布局** - 网络速率采用固定宽度列，数值变化不会推动其它状态项
- **Popover 详情** - 左键打开 CPU、内存、网络、磁盘和功耗详情
- **历史图表** - 详情面板显示最近 60 秒数据，可在设置中调整采样点数
- **详细信息** - CPU 每核心、内存分类、多网络接口、磁盘卷和 Top 10 进程
- **设置面板** - 刷新间隔、菜单栏显示模式、图标样式、小数位、功耗项和开机自启动
- **视觉适配** - SF Symbols、动态颜色、渐变图表和深色模式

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
2. 左键点击任意状态项查看 Popover 详情，右键打开动态菜单
3. 在动态菜单中可刷新数据、打开设置、打开活动监视器或退出应用
4. 应用在后台自动刷新数据:
   - CPU/内存: 每 2 秒
   - 网络: 每 1 秒
   - 磁盘: 每 3 秒

## 测试与构建

推荐使用稳定测试入口。脚本会定位当前 Swift 工具链中的 TestingMacros 插件并显式加载，
避免不同 Xcode/CommandLineTools 环境的插件搜索路径差异：

```bash
./scripts/test.sh
```

当前工作区实测结果为 14/14 通过。普通 `swift test` 在本机当前工具链同样实测为
14/14；如果其他环境出现 TestingMacros 插件路径错误，应优先使用上述脚本，并记录实际
错误，不要把未运行的测试写成通过。

Release 构建：

```bash
swift build -c release
```

## v1.1.0 验收状态

代码已实现 Popover、60 秒历史图表、动态菜单、设置持久化、开机自启动入口、进程监控、
视觉适配和磁盘读写速度。真机 GUI 交互、性能与长稳观察结果以
[DELIVERY_REPORT.md](DELIVERY_REPORT.md) 为准；不能在当前桌面权限下观察的项目会明确标为
未验收或阻塞。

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

## 后续规划

- 温度和风扇监控
- GPU 监控
- 电池信息（笔记本）
- 自定义主题、导出数据和阈值告警

## 开发说明

项目使用 Swift 6.4、AppKit、SwiftUI、Darwin/IOKit 和 Swift Package Manager。UI 与监控类
按 `@MainActor` 组织，测试入口和当前验收证据见 DEVELOPMENT.md 与 DELIVERY_REPORT.md。

## 许可证

本项目仅供学习和个人使用。

## 致谢

灵感来源于 iStat Menus 和类似的系统监控工具。
