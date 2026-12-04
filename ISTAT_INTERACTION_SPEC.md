# iStat Menus 交互复刻规范

## 目标

将当前的 iMacStatus 应用升级为具有 iStat Menus 风格的丰富交互体验。

## iStat Menus 核心交互特性

### 1. **Popover 详细面板** (最高优先级)
当前状态：❌ 未实现
- 点击状态栏图标弹出详细的 Popover 面板
- 包含实时图表、历史数据、详细指标
- 支持交互操作（切换视图、调整设置）
- 美观的视觉设计（渐变、阴影、动画）

### 2. **历史数据图表**
当前状态：❌ 未实现
- 实时更新的线性图表
- 显示最近 N 分钟/小时的数据趋势
- 支持多条数据系列（不同颜色）
- 平滑的动画过渡

### 3. **增强的菜单系统**
当前状态：⚠️ 基础实现（仅简单菜单）
- 分层级的菜单结构
- 显示实时数据的菜单项（动态更新）
- 包含操作按钮（刷新、打开活动监视器等）
- 子菜单（设置、关于等）

### 4. **设置面板**
当前状态：❌ 未实现
- 独立的设置窗口
- 刷新间隔配置
- 显示格式选项
- 颜色主题选择
- 开机自启动

### 5. **视觉增强**
当前状态：⚠️ 基础（仅 Emoji 图标）
- 支持自定义图标（SF Symbols）
- 彩色指示器（使用率高时变红）
- 进度条/圆环显示
- 动画效果

### 6. **详细的系统信息**
当前状态：⚠️ 部分实现
- 进程列表（Top 进程）
- 每个核心的 CPU 使用率
- 分类的内存使用（App Memory, Wired, Compressed 等）
- 每个磁盘的详细信息
- 每个网络接口的统计

## 实现任务分解

### Task 1: Popover 详细面板核心框架 🎯
**优先级**: P0 (关键路径)
**预估工作量**: 2-3 小时
**目标**:
- 创建基础 Popover 视图框架
- 实现点击状态栏图标弹出 Popover
- 建立数据传递机制（Monitor → Popover）
- 创建 SwiftUI 视图结构

**交付物**:
- `Sources/iMacStatus/Views/PopoverView.swift` - 主 Popover 容器
- `Sources/iMacStatus/Views/PopoverHostingView.swift` - SwiftUI hosting
- `Sources/iMacStatus/MenuBar/StatusBarItem.swift` - 更新以支持 Popover
- 可点击弹出的基础面板（即使内容简单）

**验证标准**:
- 点击任意状态栏图标能弹出 Popover
- Popover 显示基本布局
- 点击外部能关闭 Popover

---

### Task 2: 历史数据存储与图表引擎 📊
**优先级**: P0 (关键路径，Task 1 的延续)
**预估工作量**: 2-3 小时
**目标**:
- 实现历史数据环形缓冲区
- 集成 SwiftUI Charts 框架
- 创建实时更新的线性图表组件
- 实现 CPU/内存/网络的图表视图

**交付物**:
- `Sources/iMacStatus/Models/HistoryBuffer.swift` - 历史数据缓冲
- `Sources/iMacStatus/Views/Charts/LineChartView.swift` - 通用图表组件
- `Sources/iMacStatus/Views/Charts/CPUChartView.swift` - CPU 图表
- `Sources/iMacStatus/Views/Charts/MemoryChartView.swift` - 内存图表
- `Sources/iMacStatus/Views/Charts/NetworkChartView.swift` - 网络图表

**验证标准**:
- 图表实时更新显示最近 60 秒数据
- 多条数据系列显示不同颜色
- 图表有平滑动画

---

### Task 3: 增强的菜单系统 📋
**优先级**: P1 (重要但可独立)
**预估工作量**: 1.5-2 小时
**目标**:
- 重构当前的简单菜单
- 添加层级结构和动态更新
- 集成快捷操作（打开活动监视器、刷新等）
- 添加"设置"和"关于"子菜单

**交付物**:
- `Sources/iMacStatus/MenuBar/EnhancedMenu.swift` - 增强菜单构建器
- 更新所有 StatusBarItem 子类使用新菜单
- 动态更新的菜单项显示实时数据

**验证标准**:
- 右键显示丰富的菜单结构
- 菜单项实时显示当前数据
- 快捷操作可正常工作

---

### Task 4: 设置面板与持久化 ⚙️
**优先级**: P1 (重要但可独立)
**预估工作量**: 2-2.5 小时
**目标**:
- 创建设置窗口（SwiftUI）
- 实现 UserDefaults 持久化
- 添加刷新间隔、显示格式、主题配置
- 实现开机自启动

**交付物**:
- `Sources/iMacStatus/Views/SettingsView.swift` - 设置窗口
- `Sources/iMacStatus/Utils/Settings.swift` - 设置管理
- `Sources/iMacStatus/Utils/LaunchAtLogin.swift` - 自启动支持
- 更新 Monitors 支持可配置的刷新间隔

**验证标准**:
- 可从菜单打开设置窗口
- 设置更改立即生效并持久化
- 重启应用后设置保留

---

### Task 5: 详细系统信息（进程、核心等）🔍
**优先级**: P2 (增强功能)
**预估工作量**: 2-3 小时
**目标**:
- 实现进程监控（Top CPU/Memory 进程）
- 每核心 CPU 使用率
- 分类的内存信息
- 每个磁盘和网络接口的详细信息

**交付物**:
- `Sources/iMacStatus/Monitors/ProcessMonitor.swift` - 进程监控
- 更新 `CPUMonitor.swift` 支持每核心数据
- `Sources/iMacStatus/Views/DetailedViews/ProcessListView.swift` - 进程列表视图
- 在 Popover 中显示详细信息

**验证标准**:
- Popover 显示 Top 10 进程
- 显示每个 CPU 核心的使用率
- 内存按类别显示（App/Wired/Compressed/Cached）

---

### Task 6: 视觉美化与动画 🎨
**优先级**: P2 (增强功能)
**预估工作量**: 1.5-2 小时
**目标**:
- 替换 Emoji 为 SF Symbols
- 实现动态颜色（使用率高时变色）
- 添加图表和 Popover 动画
- 实现深色模式支持

**交付物**:
- 更新所有 StatusBarItem 使用 SF Symbols
- `Sources/iMacStatus/Utils/ColorScheme.swift` - 颜色方案
- 实现渐变和阴影效果
- 平滑的过渡动画

**验证标准**:
- 状态栏图标使用 SF Symbols
- CPU > 80% 时图标变红
- Popover 有淡入淡出动画
- 支持深色模式

---

## 技术栈选择

### UI 框架
- **状态栏**: AppKit (NSStatusItem, NSMenu)
- **Popover**: AppKit (NSPopover) + SwiftUI (内容)
- **设置窗口**: 纯 SwiftUI
- **图表**: SwiftUI Charts (iOS 16+ / macOS 13+)

### 数据存储
- **设置**: UserDefaults
- **历史数据**: 内存中的环形缓冲区（无需持久化）

### 并发
- **Swift 6 Concurrency**: @MainActor, async/await
- **Timer**: 使用 Combine 或 async/await 实现

## 依赖关系

```
Task 1 (Popover) → Task 2 (图表) → Task 5 (详细信息)
Task 1 (Popover) → Task 6 (视觉美化)
Task 3 (菜单) ← Task 4 (设置)
```

关键路径: Task 1 → Task 2 → Task 5

## 总预估工作量
- 核心功能 (P0): 4-6 小时
- 重要功能 (P1): 3.5-4.5 小时
- 增强功能 (P2): 3.5-5 小时
- **总计**: 11-15.5 小时

## 成功标准

应用完成后应具备:
1. ✅ 点击状态栏图标弹出详细 Popover
2. ✅ Popover 显示实时更新的图表
3. ✅ 丰富的菜单系统
4. ✅ 功能完善的设置面板
5. ✅ 详细的系统信息（进程、核心等）
6. ✅ 美观的视觉设计（动画、颜色、图标）
7. ✅ 良好的性能（无明显卡顿）

---

*Created: 2026-12-04*
*Target: iStat Menus 风格的 macOS 系统监控应用*
