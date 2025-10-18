#!/bin/bash

# RightFlow 权限请求脚本
# 用于在安装后自动请求必要的系统权限

set -e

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

# 应用路径
APP_PATH="/Applications/RightFlow.app"
BUNDLE_ID="com.MacGo.RightClicks"

log "开始请求 RightFlow 权限..."

# 检查应用是否存在
if [ ! -d "$APP_PATH" ]; then
    error "找不到应用: $APP_PATH"
    exit 1
fi

# 1. 请求辅助功能权限
log "请求辅助功能权限..."
# 使用 osascript 打开系统偏好设置
osascript << 'EOF'
tell application "System Preferences"
    activate
    set current pane to pane "com.apple.preference.security"
    delay 2
    tell application "System Events"
        tell process "System Preferences"
            click button "Privacy" of tab group 1 of window 1
            delay 1
            click button "Accessibility" of group 1 of tab group 1 of group 1 of window 1
        end tell
    end tell
end tell
EOF

# 2. 请求屏幕录制权限
log "请求屏幕录制权限..."
osascript << 'EOF'
tell application "System Preferences"
    activate
    set current pane to pane "com.apple.preference.security"
    delay 2
    tell application "System Events"
        tell process "System Preferences"
            click button "Privacy" of tab group 1 of window 1
            delay 1
            click button "Screen Recording" of group 1 of tab group 1 of group 1 of window 1
        end tell
    end tell
end tell
EOF

# 3. 请求自动化权限
log "请求自动化权限..."
osascript << 'EOF'
tell application "System Preferences"
    activate
    set current pane to pane "com.apple.preference.security"
    delay 2
    tell application "System Events"
        tell process "System Preferences"
            click button "Privacy" of tab group 1 of window 1
            delay 1
            click button "Automation" of group 1 of tab group 1 of group 1 of window 1
        end tell
    end tell
end tell
EOF

# 4. 请求 Full Disk Access 权限
log "请求 Full Disk Access 权限..."
osascript << 'EOF'
tell application "System Preferences"
    activate
    set current pane to pane "com.apple.preference.security"
    delay 2
    tell application "System Events"
        tell process "System Preferences"
            click button "Privacy" of tab group 1 of window 1
            delay 1
            click button "Full Disk Access" of group 1 of tab group 1 of group 1 of window 1
        end tell
    end tell
end tell
EOF

# 5. 启动应用以触发权限请求
log "启动应用以触发权限请求..."
open -a "$APP_PATH" 2>/dev/null || true

# 等待应用启动
sleep 5

# 显示权限设置说明对话框
log "显示权限设置说明..."
osascript << 'EOF'
display dialog "RightFlow 权限设置

为了 RightFlow 正常工作，需要授予以下权限：

1. 辅助功能权限 - 用于控制其他应用
2. 屏幕录制权限 - 用于屏幕截图功能
3. 自动化权限 - 用于自动化操作
4. Full Disk Access 权限 - 用于文件操作

请按照以下步骤设置：
1. 系统偏好设置已自动打开
2. 在左侧选择相应的权限类别
3. 点击锁图标并输入密码
4. 勾选 RightFlow 应用

设置完成后，RightFlow 将可以正常工作。" buttons {"我知道了", "稍后设置"} default button 1 with title "RightFlow 权限设置"
EOF

# 6. 检查权限状态
log "检查权限状态..."

# 检查辅助功能权限
if sqlite3 /Library/Application\ Support/com.apple.TCC/TCC.db "SELECT auth_value FROM access WHERE service='kTCCServiceAccessibility' AND client='$BUNDLE_ID';" 2>/dev/null | grep -q "2"; then
    log "✓ 辅助功能权限已授予"
else
    warn "✗ 辅助功能权限未授予"
fi

# 检查屏幕录制权限
if sqlite3 /Library/Application\ Support/com.apple.TCC/TCC.db "SELECT auth_value FROM access WHERE service='kTCCServiceScreenCapture' AND client='$BUNDLE_ID';" 2>/dev/null | grep -q "2"; then
    log "✓ 屏幕录制权限已授予"
else
    warn "✗ 屏幕录制权限未授予"
fi

# 检查 Full Disk Access 权限
if sqlite3 /Library/Application\ Support/com.apple.TCC/TCC.db "SELECT auth_value FROM access WHERE service='kTCCServiceSystemPolicyAllFiles' AND client='$BUNDLE_ID';" 2>/dev/null | grep -q "2"; then
    log "✓ Full Disk Access 权限已授予"
else
    warn "✗ Full Disk Access 权限未授予"
fi

# 7. 启用 Finder 扩展
log "启用 Finder 扩展..."
EXTENSION_PATH="$APP_PATH/Contents/PlugIns/FinderSyncExt.appex"

if [ -d "$EXTENSION_PATH" ]; then
    # 启用扩展
    pluginkit -a "$EXTENSION_PATH" || warn "无法启用 Finder 扩展"
    pluginkit -e use -i com.MacGo.RightClicks.FinderSyncExt || warn "无法强制启用扩展"
    
    # 重启 Finder 以加载扩展
    killall Finder 2>/dev/null || true
    sleep 2
    
    log "✓ Finder 扩展已启用"
else
    warn "✗ 找不到 Finder 扩展"
fi

log "权限请求完成！"
log "如果某些权限未授予，请手动在系统偏好设置中设置"

# 清理临时文件
rm -f "/tmp/rightflow_permissions.sh" 2>/dev/null || true

exit 0

