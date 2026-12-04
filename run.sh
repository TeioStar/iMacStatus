#!/bin/bash
# iMacStatus 启动脚本

echo "正在构建 iMacStatus..."
swift build -c release

if [ $? -eq 0 ]; then
    echo "✓ 构建成功"
    echo "正在启动 iMacStatus..."
    ./.build/release/iMacStatus &
    echo "✓ iMacStatus 已在后台运行"
    echo "  状态栏应显示监控图标"
    echo "  使用 'killall iMacStatus' 停止应用"
else
    echo "✗ 构建失败"
    exit 1
fi
