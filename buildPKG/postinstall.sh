#!/bin/bash

# RightFlow 安装后脚本
# 用于设置权限、激活 Finder 扩展和触发权限请求

set -e

# 配置变量
BUNDLE_ID="com.MacGo.RightClicks"
APP_PATH="/Applications/RightFlow.app"
SCRIPTS_DIR="/Applications/RightFlow.app/Contents/Resources"

# 日志函数
log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> /var/log/rightflow_install.log 2>/dev/null || true
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1"
}

warn() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - WARNING: $1" >> /var/log/rightflow_install.log 2>/dev/null || true
    echo "WARNING: $1"
}

# 检查应用是否存在
if [ ! -d "$APP_PATH" ]; then
    warn "找不到应用: $APP_PATH"
    exit 1
fi

log "开始 RightFlow 安装后配置..."

# 1. 设置应用权限
log "设置应用权限..."
chmod -R 755 "$APP_PATH"
chmod +x "$APP_PATH/Contents/MacOS/RightFlow" 2>/dev/null || true

# 2. 使用 tccutil 重置权限，让应用出现在权限列表中
log "重置权限状态以添加到权限列表..."
tccutil reset Accessibility "$BUNDLE_ID" 2>/dev/null || warn "无法重置辅助功能权限"
tccutil reset ScreenCapture "$BUNDLE_ID" 2>/dev/null || warn "无法重置屏幕录制权限"
tccutil reset AppleEvents "$BUNDLE_ID" 2>/dev/null || warn "无法重置自动化权限"
tccutil reset SystemPolicyAllFiles "$BUNDLE_ID" 2>/dev/null || warn "无法重置 Full Disk Access 权限"
tccutil reset Files "$BUNDLE_ID" 2>/dev/null || warn "无法重置文件访问权限"

# 3. 激活 Finder 扩展
log "激活 Finder 扩展..."
EXTENSION_PATH="$APP_PATH/Contents/PlugIns/FinderSyncExt.appex"

if [ -d "$EXTENSION_PATH" ]; then
    # 启用扩展
    pluginkit -a "$EXTENSION_PATH" 2>/dev/null || warn "无法启用 Finder 扩展"
    pluginkit -e use -i com.MacGo.RightClicks.FinderSyncExt 2>/dev/null || warn "无法强制启用扩展"
    
    # 重启 Finder 以加载扩展
    log "重启 Finder 以加载扩展..."
    killall Finder 2>/dev/null || true
    sleep 2
    
    log "Finder 扩展已激活"
else
    warn "找不到 Finder 扩展: $EXTENSION_PATH"
fi

# 4. 尝试触发权限请求（可选，如果需要）
# 注意：某些权限需要在应用运行时才能请求
log "尝试触发权限请求..."

# 先终止可能正在运行的应用
pkill -f "RightFlow" 2>/dev/null || true
sleep 1

# 启动应用以触发权限请求
log "启动应用以触发权限请求..."
open -a "$APP_PATH" 2>/dev/null || warn "无法启动应用"

# 等待应用启动
sleep 3

# 尝试调用权限脚本（如果存在）
if [ -f "$SCRIPTS_DIR/simple_permissions.sh" ]; then
    log "执行权限脚本..."
    bash "$SCRIPTS_DIR/simple_permissions.sh" 2>/dev/null || warn "权限脚本执行失败"
fi

# 5. 等待一段时间让权限请求完成
sleep 2

# 6. 终止应用（可选，如果需要）
# pkill -f "RightFlow" 2>/dev/null || true

log "安装后配置完成"
log "应用已添加到系统权限列表，请在系统偏好设置中手动启用所需权限"

exit 0




