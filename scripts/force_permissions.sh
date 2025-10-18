#!/bin/bash

# 强制添加应用到权限列表的脚本
# 使用更直接的方法将应用添加到系统权限列表中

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

log "开始强制添加 RightFlow 到权限列表..."

# 1. 使用 sqlite3 直接操作 TCC 数据库
log "直接操作 TCC 数据库..."

TCC_DB="/Library/Application Support/com.apple.TCC/TCC.db"

if [ -f "$TCC_DB" ]; then
    log "找到 TCC 数据库，尝试直接添加权限条目..."
    
    # 创建临时 SQL 脚本
    cat > "/tmp/force_permissions.sql" << EOF
-- 添加辅助功能权限
INSERT OR IGNORE INTO access (service, client, client_type, auth_value, auth_reason, auth_version, csreq, policy_id, indirect_object_identifier, indirect_object_code_identity, indirect_object_identifier_type, flags, last_modified, pid, pid_version, boot_uuid, last_reminded) 
VALUES ('kTCCServiceAccessibility', '$BUNDLE_ID', 1, 0, 1, 1, NULL, 1, NULL, NULL, NULL, 0, $(date +%s), 0, 0, NULL, 0);

-- 添加屏幕录制权限
INSERT OR IGNORE INTO access (service, client, client_type, auth_value, auth_reason, auth_version, csreq, policy_id, indirect_object_identifier, indirect_object_code_identity, indirect_object_identifier_type, flags, last_modified, pid, pid_version, boot_uuid, last_reminded) 
VALUES ('kTCCServiceScreenCapture', '$BUNDLE_ID', 1, 0, 1, 1, NULL, 1, NULL, NULL, NULL, 0, $(date +%s), 0, 0, NULL, 0);

-- 添加自动化权限
INSERT OR IGNORE INTO access (service, client, client_type, auth_value, auth_reason, auth_version, csreq, policy_id, indirect_object_identifier, indirect_object_code_identity, indirect_object_identifier_type, flags, last_modified, pid, pid_version, boot_uuid, last_reminded) 
VALUES ('kTCCServiceAppleEvents', '$BUNDLE_ID', 1, 0, 1, 1, NULL, 1, NULL, NULL, NULL, 0, $(date +%s), 0, 0, NULL, 0);

-- 添加 Full Disk Access 权限
INSERT OR IGNORE INTO access (service, client, client_type, auth_value, auth_reason, auth_version, csreq, policy_id, indirect_object_identifier, indirect_object_code_identity, indirect_object_identifier_type, flags, last_modified, pid, pid_version, boot_uuid, last_reminded) 
VALUES ('kTCCServiceSystemPolicyAllFiles', '$BUNDLE_ID', 1, 0, 1, 1, NULL, 1, NULL, NULL, NULL, 0, $(date +%s), 0, 0, NULL, 0);

-- 添加文件访问权限
INSERT OR IGNORE INTO access (service, client, client_type, auth_value, auth_reason, auth_version, csreq, policy_id, indirect_object_identifier, indirect_object_code_identity, indirect_object_identifier_type, flags, last_modified, pid, pid_version, boot_uuid, last_reminded) 
VALUES ('kTCCServiceFiles', '$BUNDLE_ID', 1, 0, 1, 1, NULL, 1, NULL, NULL, NULL, 0, $(date +%s), 0, 0, NULL, 0);
EOF

    # 执行 SQL 脚本
    if sqlite3 "$TCC_DB" < "/tmp/force_permissions.sql" 2>/dev/null; then
        log "✓ 成功添加到 TCC 数据库"
    else
        warn "✗ 无法直接操作 TCC 数据库（可能需要管理员权限）"
    fi
    
    # 清理临时文件
    rm -f "/tmp/force_permissions.sql" 2>/dev/null || true
else
    warn "找不到 TCC 数据库: $TCC_DB"
fi

# 2. 使用 tccutil 重置权限
log "使用 tccutil 重置权限..."
tccutil reset Accessibility "$BUNDLE_ID" 2>/dev/null || true
tccutil reset ScreenCapture "$BUNDLE_ID" 2>/dev/null || true
tccutil reset AppleEvents "$BUNDLE_ID" 2>/dev/null || true
tccutil reset SystemPolicyAllFiles "$BUNDLE_ID" 2>/dev/null || true
tccutil reset Files "$BUNDLE_ID" 2>/dev/null || true

# 3. 启动应用以触发权限请求
log "启动应用以触发权限请求..."
open -a "$APP_PATH" 2>/dev/null || true
sleep 5

# 4. 尝试通过 AppleScript 触发权限请求
log "通过 AppleScript 触发权限请求..."
osascript << 'EOF'
tell application "System Events"
    try
        tell application "RightFlow" to activate
        delay 2
        -- 尝试触发各种权限请求
        tell process "RightFlow"
            try
                set frontmost to true
                -- 尝试访问需要权限的功能
                try
                    click button 1 of window 1
                end try
            end try
        end tell
    end try
end tell
EOF

# 5. 等待权限请求
sleep 3

# 6. 终止应用
log "终止应用..."
pkill -f "RightFlow" 2>/dev/null || true
sleep 2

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

# 8. 显示权限设置说明
log "显示权限设置说明..."
osascript << 'EOF'
display dialog "RightFlow 权限设置

应用已尝试添加到系统权限列表，请按照以下步骤完成权限设置：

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

log "权限强制添加完成！"
log "请检查系统偏好设置中的权限列表"

exit 0

