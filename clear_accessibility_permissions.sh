#!/bin/bash

# 清除辅助功能权限的脚本
echo "🔧 开始清除辅助功能权限..."

# 方法1：重置辅助功能权限数据库
echo "方法1：重置辅助功能权限数据库"
sudo tccutil reset Accessibility

# 方法2：清除特定应用的权限（替换为你的应用Bundle ID）
echo "方法2：清除特定应用权限"
sudo tccutil reset Accessibility com.MacGo.RightClicks

# 方法3：清除所有TCC权限（谨慎使用）
# echo "方法3：清除所有TCC权限"
# sudo tccutil reset All

echo "✅ 权限清除完成！"
echo "请重新运行应用来测试权限弹窗"

