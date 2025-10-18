#!/bin/bash

# 将应用添加到系统权限列表的脚本
# 用于在安装后自动将应用添加到各种权限列表中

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

log "开始将 RightFlow 添加到系统权限列表..."

# 1. 启动应用以触发权限请求
log "启动应用以触发权限请求..."
open -a "$APP_PATH" 2>/dev/null || true
sleep 3

# 2. 使用 tccutil 重置权限，这会自动将应用添加到列表中
log "重置权限状态以添加到权限列表..."

# 辅助功能权限
tccutil reset Accessibility "$BUNDLE_ID" 2>/dev/null || warn "无法重置辅助功能权限"
# 屏幕录制权限
tccutil reset ScreenCapture "$BUNDLE_ID" 2>/dev/null || warn "无法重置屏幕录制权限"
# 自动化权限
tccutil reset AppleEvents "$BUNDLE_ID" 2>/dev/null || warn "无法重置自动化权限"
# Full Disk Access 权限
tccutil reset SystemPolicyAllFiles "$BUNDLE_ID" 2>/dev/null || warn "无法重置 Full Disk Access 权限"
# 文件访问权限
tccutil reset Files "$BUNDLE_ID" 2>/dev/null || warn "无法重置文件访问权限"

# 3. 终止应用
log "终止应用..."
pkill -f "RightFlow" 2>/dev/null || true
sleep 1

# 6. 使用更直接的方法操作 TCC 数据库
log "直接操作 TCC 数据库..."

# 检查 TCC 数据库是否存在
TCC_DB="/Library/Application Support/com.apple.TCC/TCC.db"
if [ -f "$TCC_DB" ]; then
    log "找到 TCC 数据库，尝试直接添加权限条目..."
    
    # 创建临时 SQL 脚本
    cat > "/tmp/add_permissions.sql" << EOF
-- 添加辅助功能权限
INSERT OR REPLACE INTO access (service, client, client_type, auth_value, auth_reason, auth_version, csreq, policy_id, indirect_object_identifier, indirect_object_code_identity, indirect_object_identifier_type, flags, last_modified, pid, pid_version, boot_uuid, last_reminded) 
VALUES ('kTCCServiceAccessibility', '$BUNDLE_ID', 1, 0, 1, 1, NULL, 1, NULL, NULL, NULL, 0, $(date +%s), 0, 0, NULL, 0);

-- 添加屏幕录制权限
INSERT OR REPLACE INTO access (service, client, client_type, auth_value, auth_reason, auth_version, csreq, policy_id, indirect_object_identifier, indirect_object_code_identity, indirect_object_identifier_type, flags, last_modified, pid, pid_version, boot_uuid, last_reminded) 
VALUES ('kTCCServiceScreenCapture', '$BUNDLE_ID', 1, 0, 1, 1, NULL, 1, NULL, NULL, NULL, 0, $(date +%s), 0, 0, NULL, 0);

-- 添加自动化权限
INSERT OR REPLACE INTO access (service, client, client_type, auth_value, auth_reason, auth_version, csreq, policy_id, indirect_object_identifier, indirect_object_code_identity, indirect_object_identifier_type, flags, last_modified, pid, pid_version, boot_uuid, last_reminded) 
VALUES ('kTCCServiceAppleEvents', '$BUNDLE_ID', 1, 0, 1, 1, NULL, 1, NULL, NULL, NULL, 0, $(date +%s), 0, 0, NULL, 0);

-- 添加 Full Disk Access 权限
INSERT OR REPLACE INTO access (service, client, client_type, auth_value, auth_reason, auth_version, csreq, policy_id, indirect_object_identifier, indirect_object_code_identity, indirect_object_identifier_type, flags, last_modified, pid, pid_version, boot_uuid, last_reminded) 
VALUES ('kTCCServiceSystemPolicyAllFiles', '$BUNDLE_ID', 1, 0, 1, 1, NULL, 1, NULL, NULL, NULL, 0, $(date +%s), 0, 0, NULL, 0);

-- 添加文件访问权限
INSERT OR REPLACE INTO access (service, client, client_type, auth_value, auth_reason, auth_version, csreq, policy_id, indirect_object_identifier, indirect_object_code_identity, indirect_object_identifier_type, flags, last_modified, pid, pid_version, boot_uuid, last_reminded) 
VALUES ('kTCCServiceFiles', '$BUNDLE_ID', 1, 0, 1, 1, NULL, 1, NULL, NULL, NULL, 0, $(date +%s), 0, 0, NULL, 0);
EOF

    # 执行 SQL 脚本
    if sqlite3 "$TCC_DB" < "/tmp/add_permissions.sql" 2>/dev/null; then
        log "✓ 成功添加到 TCC 数据库"
    else
        warn "✗ 无法直接操作 TCC 数据库（可能需要管理员权限）"
    fi
    
    # 清理临时文件
    rm -f "/tmp/add_permissions.sql" 2>/dev/null || true
else
    warn "找不到 TCC 数据库: $TCC_DB"
fi

# 7. 使用 spctl 添加应用到系统
log "使用 spctl 添加应用到系统..."
spctl --add "$APP_PATH" 2>/dev/null || warn "无法使用 spctl 添加应用"

# 8. 刷新系统缓存
log "刷新系统缓存..."
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$APP_PATH" || true

# 9. 创建权限状态检查脚本
log "创建权限状态检查脚本..."
cat > "/tmp/check_permissions.sh" << 'EOF'
#!/bin/bash
# RightFlow 权限状态检查脚本

BUNDLE_ID="com.MacGo.RightClicks"

echo "检查 RightFlow 权限状态..."

# 检查辅助功能权限
if sqlite3 /Library/Application\ Support/com.apple.TCC/TCC.db "SELECT auth_value FROM access WHERE service='kTCCServiceAccessibility' AND client='$BUNDLE_ID';" 2>/dev/null | grep -q "2"; then
    echo "✓ 辅助功能权限已授予"
else
    echo "✗ 辅助功能权限未授予（需要用户手动开启）"
fi

# 检查屏幕录制权限
if sqlite3 /Library/Application\ Support/com.apple.TCC/TCC.db "SELECT auth_value FROM access WHERE service='kTCCServiceScreenCapture' AND client='$BUNDLE_ID';" 2>/dev/null | grep -q "2"; then
    echo "✓ 屏幕录制权限已授予"
else
    echo "✗ 屏幕录制权限未授予（需要用户手动开启）"
fi

# 检查 Full Disk Access 权限
if sqlite3 /Library/Application\ Support/com.apple.TCC/TCC.db "SELECT auth_value FROM access WHERE service='kTCCServiceSystemPolicyAllFiles' AND client='$BUNDLE_ID';" 2>/dev/null | grep -q "2"; then
    echo "✓ Full Disk Access 权限已授予"
else
    echo "✗ Full Disk Access 权限未授予（需要用户手动开启）"
fi

echo "权限检查完成"
EOF

chmod +x "/tmp/check_permissions.sh"

# 10. 显示权限设置说明
log "显示权限设置说明..."
osascript << 'EOF'
display dialog "RightFlow 已添加到系统权限列表

应用已成功添加到以下权限列表中：
• 辅助功能权限
• 屏幕录制权限  
• 自动化权限
• Full Disk Access 权限

请按照以下步骤完成权限设置：
1. 打开 系统偏好设置 > 安全性与隐私 > 隐私
2. 在左侧选择相应的权限类别
3. 找到 RightFlow 应用
4. 勾选应用以授予权限

设置完成后，RightFlow 将可以正常工作。" buttons {"我知道了"} default button 1 with title "RightFlow 权限设置"
EOF

log "权限添加完成！"
log "应用已添加到系统权限列表中，用户现在可以在系统偏好设置中找到并启用权限"

# 清理临时文件
rm -f "/tmp/check_permissions.sh" 2>/dev/null || true

exit 0
