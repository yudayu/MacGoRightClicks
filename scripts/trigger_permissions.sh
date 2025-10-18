#!/bin/bash

# 触发权限请求的脚本
# 通过实际运行应用来触发系统权限请求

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

log "开始触发 RightFlow 权限请求..."

# 1. 首先重置所有权限状态
log "重置权限状态..."
tccutil reset Accessibility "$BUNDLE_ID" 2>/dev/null || true
tccutil reset ScreenCapture "$BUNDLE_ID" 2>/dev/null || true
tccutil reset AppleEvents "$BUNDLE_ID" 2>/dev/null || true
tccutil reset SystemPolicyAllFiles "$BUNDLE_ID" 2>/dev/null || true
tccutil reset Files "$BUNDLE_ID" 2>/dev/null || true

# 2. 启动应用以触发权限请求
log "启动应用以触发权限请求..."
open -a "$APP_PATH" 2>/dev/null || true

# 等待应用启动并触发权限请求
sleep 5

# 3. 尝试访问需要权限的功能来触发权限请求
log "尝试触发各种权限请求..."

# 触发辅助功能权限请求
osascript << 'EOF'
tell application "System Events"
    try
        tell application "RightFlow" to activate
        delay 1
        -- 尝试访问辅助功能相关功能
        tell process "RightFlow"
            try
                set frontmost to true
            end try
        end tell
    end try
end tell
EOF

# 触发屏幕录制权限请求
osascript << 'EOF'
tell application "System Events"
    try
        tell application "RightFlow" to activate
        delay 1
        -- 尝试触发屏幕录制相关功能
        tell process "RightFlow"
            try
                set frontmost to true
            end try
        end tell
    end try
end tell
EOF

# 4. 等待权限请求对话框出现
log "等待权限请求对话框..."
sleep 3

# 5. 终止应用
log "终止应用..."
pkill -f "RightFlow" 2>/dev/null || true
sleep 2

# 6. 再次启动应用以确保权限请求被触发
log "再次启动应用以确保权限请求..."
open -a "$APP_PATH" 2>/dev/null || true
sleep 3
pkill -f "RightFlow" 2>/dev/null || true

# 7. 检查权限状态
log "检查权限状态..."

# 检查是否已添加到权限列表
if sqlite3 /Library/Application\ Support/com.apple.TCC/TCC.db "SELECT client FROM access WHERE service='kTCCServiceSystemPolicyAllFiles' AND client='$BUNDLE_ID';" 2>/dev/null | grep -q "$BUNDLE_ID"; then
    log "✓ 应用已添加到 Full Disk Access 权限列表"
else
    warn "✗ 应用未添加到 Full Disk Access 权限列表"
fi

if sqlite3 /Library/Application\ Support/com.apple.TCC/TCC.db "SELECT client FROM access WHERE service='kTCCServiceAccessibility' AND client='$BUNDLE_ID';" 2>/dev/null | grep -q "$BUNDLE_ID"; then
    log "✓ 应用已添加到辅助功能权限列表"
else
    warn "✗ 应用未添加到辅助功能权限列表"
fi

if sqlite3 /Library/Application\ Support/com.apple.TCC/TCC.db "SELECT client FROM access WHERE service='kTCCServiceScreenCapture' AND client='$BUNDLE_ID';" 2>/dev/null | grep -q "$BUNDLE_ID"; then
    log "✓ 应用已添加到屏幕录制权限列表"
else
    warn "✗ 应用未添加到屏幕录制权限列表"
fi

log "权限触发完成！"
log "请检查系统偏好设置中的权限列表"

exit 0

