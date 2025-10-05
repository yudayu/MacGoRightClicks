#!/bin/bash

# 脚本1：禁止系统启动屏幕保护程序
# 使用咖啡因（caffeine）来防止屏幕保护程序启动

echo "=== 禁止屏幕保护程序 ==="
echo "脚本名称: 禁止屏幕保护程序"
echo "执行时间: $(date)"
echo ""

# 检查咖啡因是否已安装
if ! command -v caffeine &> /dev/null; then
    echo "❌ 错误: 咖啡因（caffeine）未安装"
    echo "请先安装咖啡因:"
    echo "  brew install --cask caffeine"
    echo "  或者从 App Store 安装 Caffeine"
    exit 1
fi

echo "✅ 咖啡因已安装，正在启动..."

# 启动咖啡因（防止屏幕保护程序）
caffeinate -dims &

# 获取咖啡因进程ID
CAFFEINE_PID=$!

echo "✅ 屏幕保护程序已被禁止"
echo "咖啡因进程ID: $CAFFEINE_PID"
echo ""
echo "💡 提示:"
echo "- 咖啡因正在后台运行，防止屏幕保护程序启动"
echo "- 要恢复屏幕保护程序，请运行'恢复屏幕保护程序'脚本"
echo "- 或者手动关闭咖啡因应用"
echo ""

echo "脚本执行完成！"
