# 快速开始

## 5 分钟上手

### 1. 检查环境

```bash
# 确认 Swift 已安装
swift --version
# 应显示: Apple Swift version 6.4 或更高
```

### 2. 构建项目

```bash
# Debug 版本(开发用)
swift build

# Release 版本(日常使用)
swift build -c release
```

### 3. 运行

```bash
# 方式 1: 使用启动脚本
./run.sh

# 方式 2: 直接运行
./.build/release/iMacStatus &

# 方式 3: 使用 swift run
swift run
```

### 4. 查看状态栏

运行后,在屏幕顶部右侧会看到 4 个新图标:
- ⚙️ **12.5%** - CPU 使用率
- 🧠 **8.2 GB** - 已用内存
- 🌐 **↓1.2 MB/s ↑120 KB/s** - 网络速度
- 💾 **180 GB** - 可用磁盘空间

### 5. 交互

- **点击图标**: 显示简单菜单
- **右键/选择退出**: 关闭应用

### 6. 停止应用

```bash
killall iMacStatus
```

## 验证功能

运行测试脚本:
```bash
./test.swift
```

应该看到系统信息输出,确认 API 正常工作。

## 下一步

- 阅读 [README.md](README.md) 了解完整功能
- 阅读 [DEVELOPMENT.md](DEVELOPMENT.md) 学习架构和扩展方法
- 修改代码,自定义你的监控项
