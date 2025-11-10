#!/bin/bash

# 公证测试脚本
# 用于验证公证配置是否正确

echo "🔍 测试公证配置..."

# 检查必要的工具
echo "检查公证工具..."
if command -v xcrun >/dev/null 2>&1; then
    echo "✅ xcrun 可用"
else
    echo "❌ xcrun 不可用，请安装 Xcode Command Line Tools"
    exit 1
fi

# 检查 notarytool
if xcrun notarytool --help >/dev/null 2>&1; then
    echo "✅ notarytool 可用"
else
    echo "❌ notarytool 不可用，请更新 Xcode"
    exit 1
fi

# 检查 stapler
if xcrun stapler --help 2>&1 | grep -q "Usage:"; then
    echo "✅ stapler 可用"
else
    echo "❌ stapler 不可用，请更新 Xcode"
    exit 1
fi

echo ""
echo "📋 请提供以下信息来配置公证："
echo "1. Apple ID 邮箱地址"
echo "2. 应用专用密码（16位格式：abcd-efgh-ijkl-mnop）"
echo "3. 开发团队 ID（当前：32PM2B225A）"
echo ""
echo "💡 获取应用专用密码："
echo "   访问 https://appleid.apple.com"
echo "   登录 → 安全 → 生成密码"
echo "   输入标签：RightFlow Notarization"
