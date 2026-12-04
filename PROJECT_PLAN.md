# iStat 交互复刻 - 实施计划总览

## 🎯 项目目标
将 iMacStatus 应用升级为具有 iStat Menus 风格的丰富交互体验。

## 📊 任务总览

| 任务 | 优先级 | 状态 | 分配 | 依赖 | 规范文档 |
|------|--------|------|------|------|----------|
| Task 1: Popover 框架 | P0 🔥 | ⏳ 进行中 | codex-5.6-luna | - | ✅ TASK1_POPOVER.md |
| Task 2: 历史数据与图表 | P0 🔥 | 🔜 待启动 | - | Task 1 | ✅ TASK2_CHARTS.md |
| Task 3: 增强菜单系统 | P1 | ⏳ 进行中 | deepseek v4.1f-1017 | - | ✅ TASK3_MENU.md |
| Task 4: 设置面板 | P1 | 📋 就绪 | - | - | ✅ TASK4_SETTINGS.md |
| Task 5: 详细系统信息 | P2 | 📋 就绪 | - | Task 2 | ✅ TASK5_DETAILED_INFO.md |
| Task 6: 视觉美化 | P2 | 📋 就绪 | - | Task 1 | ✅ TASK6_VISUAL_POLISH.md |

## 🔄 执行批次

### 第一批（进行中）
- ✅ **Task 1**: Popover 框架 → codex-5.6-luna (ctx_31a7a62c8a20)
- ✅ **Task 3**: 增强菜单 → deepseek v4.1f-1017

**预计完成**: 2-4 小时

### 第二批（Task 1 完成后）
- **Task 2**: 历史数据与图表 → 建议 codex-5.6-luna
- **Task 4**: 设置面板 → 建议 deepseek v4.1f-1017

**预计完成**: 3-5 小时

### 第三批（Task 2 完成后）
- **Task 5**: 详细系统信息 → 建议 codex-5.6-luna
- **Task 6**: 视觉美化 → 建议 deepseek v4.1f-1017

**预计完成**: 3-5 小时

## 📈 关键路径
```
Task 1 (Popover) → Task 2 (图表) → Task 5 (详细信息)
```

**总预计时间**: 8-14 小时

## 🎨 核心功能实现

### ✅ 已实现（基础版本）
- CPU/内存/网络/磁盘基础监控
- 简单状态栏显示
- 基础菜单

### 🚀 待实现（iStat 风格）

#### Task 1: Popover 详细面板
- AppKit NSPopover + SwiftUI 内容
- 左键弹 Popover，右键显菜单
- 数据实时更新

#### Task 2: 历史数据与图表
- 60 秒历史数据环形缓冲
- SwiftUI Charts 实时图表
- CPU/内存/网络多系列图表

#### Task 3: 增强菜单系统
- 层级化动态菜单
- 实时数据显示（NSMenuDelegate.menuWillOpen）
- 快捷操作（打开活动监视器、刷新）

#### Task 4: 设置面板
- SwiftUI 设置窗口
- 刷新间隔、图标样式、开机自启
- UserDefaults 持久化

#### Task 5: 详细系统信息
- Top 10 CPU/内存进程
- 每核心 CPU 使用率
- 内存分类详情
- 多网络接口统计

#### Task 6: 视觉美化
- SF Symbols 图标
- 动态颜色（使用率 > 80% 变红）
- Popover 渐变背景
- 平滑动画效果

## 📂 项目结构（计划）

```
Sources/iMacStatus/
├── iMacStatus.swift
├── AppDelegate.swift
├── Models/
│   ├── SystemMetrics.swift (已有)
│   ├── HistoryBuffer.swift (Task 2)
│   └── Settings.swift (Task 4)
├── Monitors/
│   ├── CPUMonitor.swift (已有，Task 2/5 增强)
│   ├── MemoryMonitor.swift (已有，Task 5 增强)
│   ├── NetworkMonitor.swift (已有，Task 5 增强)
│   ├── DiskMonitor.swift (已有，Task 5 增强)
│   └── ProcessMonitor.swift (Task 5)
├── MenuBar/
│   ├── StatusBarItem.swift (已有，Task 1 增强)
│   ├── CPUStatusBarItem.swift (已有，Task 1/3/6 增强)
│   ├── MemoryStatusBarItem.swift (已有，Task 3/6 增强)
│   ├── NetworkStatusBarItem.swift (已有，Task 3/6 增强)
│   ├── DiskStatusBarItem.swift (已有，Task 3/6 增强)
│   └── MenuBuilder.swift (Task 3)
├── Views/
│   ├── PopoverView.swift (Task 1)
│   ├── PopoverHostingController.swift (Task 1)
│   ├── SettingsView.swift (Task 4)
│   ├── Charts/ (Task 2)
│   │   ├── LineChartView.swift
│   │   ├── CPUChartView.swift
│   │   ├── MemoryChartView.swift
│   │   └── NetworkChartView.swift
│   ├── DetailedViews/ (Task 5)
│   │   ├── ProcessListView.swift
│   │   ├── PerCoreView.swift
│   │   ├── MemoryCategoriesView.swift
│   │   ├── NetworkInterfacesView.swift
│   │   └── DiskListView.swift
│   └── Settings/ (Task 4)
│       ├── GeneralSettingsView.swift
│       ├── DisplaySettingsView.swift
│       └── ChartSettingsView.swift
└── Utils/
    ├── Formatters.swift (已有)
    ├── SystemActions.swift (Task 3)
    ├── ColorScheme.swift (Task 6)
    ├── IconProvider.swift (Task 6)
    ├── Settings.swift (Task 4)
    └── LaunchAtLogin.swift (Task 4)
```

## 🔧 技术栈

- **语言**: Swift 6.4
- **UI**: AppKit (状态栏) + SwiftUI (Popover/设置)
- **图表**: SwiftUI Charts
- **存储**: UserDefaults
- **系统 API**: Darwin, IOKit, SystemConfiguration
- **并发**: @MainActor, async/await

## ✅ 验收标准

每个任务完成后需验证：
1. 编译无错误
2. 无 Swift 6 并发警告
3. 功能按规范工作
4. 不破坏现有功能
5. 代码风格一致
6. 性能良好（无卡顿）

## 📝 协调者角色

作为协调者，我将：
1. ✅ 分发任务给 bots
2. ⏳ 监控任务进度
3. 🔍 验证交付质量
4. 🚀 启动后续批次
5. 🛠️ 解决阻塞问题
6. 📊 更新跟踪文档

## 📞 通信机制

- **Bot → 协调者**: 通过 Orca orchestration 状态消息
- **协调者 → Bot**: 通过 `orca orchestration send` handoff/question
- **跟踪文档**: ORCHESTRATION_TRACKER.md 实时更新

## 🎉 成功标准

项目完成后应具备：
1. ✅ 点击状态栏图标弹出详细 Popover
2. ✅ Popover 显示实时更新的图表
3. ✅ 丰富的层级化菜单系统
4. ✅ 功能完善的设置面板
5. ✅ 详细的系统信息（进程、核心等）
6. ✅ 美观的视觉设计（动画、颜色、图标）
7. ✅ 良好的性能（无明显卡顿）

---

**项目路径**: `/Users/tkds/orca/workspaces/iMacStaus/iStat交互复刻`  
**协调者**: Claude Opus 5.5  
**开始时间**: 2026-12-04  
**预计完成**: 2026-12-05 ~ 2026-12-06
