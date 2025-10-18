#!/bin/bash

# 简单权限请求脚本
# 通过实际运行应用并尝试访问需要权限的功能来触发权限请求

set -e

# 配置变量
BUNDLE_ID="com.MacGo.RightClicks"
APP_PATH="/Applications/RightFlow.app"

# 颜色输出
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log() {
    echo -e "${GREEN}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} $1"
}

warn() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 检查应用是否存在
if [ ! -d "$APP_PATH" ]; then
    error "找不到应用: $APP_PATH"
    exit 1
fi

log "开始简单权限请求..."

# 1. 重置权限状态
log "重置权限状态..."
tccutil reset Accessibility "$BUNDLE_ID" 2>/dev/null || true
tccutil reset ScreenCapture "$BUNDLE_ID" 2>/dev/null || true
tccutil reset AppleEvents "$BUNDLE_ID" 2>/dev/null || true
tccutil reset SystemPolicyAllFiles "$BUNDLE_ID" 2>/dev/null || true

# 2. 启动应用
log "启动应用..."
open -a "$APP_PATH" 2>/dev/null || true
sleep 3

# 3. 尝试通过 AppleScript 触发权限请求
log "尝试触发权限请求..."
osascript << 'EOF'
tell application "System Events"
    try
        tell application "RightFlow" to activate
        delay 2
        
        -- 尝试触发辅助功能权限请求
        tell process "RightFlow"
            try
                set frontmost to true
                -- 尝试点击或操作需要权限的界面元素
                try
                    click button 1 of window 1
                end try
            end try
        end tell
        
        -- 等待权限请求对话框
        delay 2
        
    end try
end tell
EOF

# 4. 等待权限请求对话框
log "等待权限请求对话框..."
sleep 5

# 5. 终止应用
log "终止应用..."
pkill -f "RightFlow" 2>/dev/null || true
sleep 2

# 6. 再次启动应用以确保权限请求
log "再次启动应用以确保权限请求..."
open -a "$APP_PATH" 2>/dev/null || true
sleep 3
pkill -f "RightFlow" 2>/dev/null || true

# 7. 显示权限设置说明
log "显示权限设置说明..."
osascript << 'EOF'
display dialog "RightFlow 权限设置

应用已启动并尝试请求权限，请按照以下步骤完成权限设置：

1. 打开 系统偏好设置 > 安全性与隐私 > 隐私
2. 在左侧选择相应的权限类别：
   • 辅助功能
   • 屏幕录制
   • 自动化
   • Full Disk Access
3. 找到 RightFlow 应用
4. 勾选应用以授予权限

如果应用没有出现在权限列表中，请手动启动应用一次，系统会自动添加。

设置完成后，RightFlow 将可以正常工作。" buttons {"我知道了"} default button 1 with title "RightFlow 权限设置"
EOF

log "简单权限请求完成！"
log "请检查系统偏好设置中的权限列表"

exit 0

