#!/bin/bash

# RightFlow 安装后脚本
# 用于设置权限、激活 Finder 扩展和触发权限请求

# 注意：不使用 set -e，因为某些非关键操作可能失败但不应该阻止安装完成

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
    warn "安装后脚本将继续执行，但某些功能可能无法正常工作"
    # 不退出，让脚本继续执行其他可能的修复操作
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
EXTENSION_ID="com.MacGo.RightClicks.FinderSyncExt"

if [ -d "$EXTENSION_PATH" ]; then
    # 步骤 1: 添加扩展（如果尚未添加）
    log "添加 Finder 扩展到系统..."
    pluginkit -a "$EXTENSION_PATH" 2>&1 | while IFS= read -r line; do
        log "  $line"
    done
    
    # 等待系统识别扩展
    sleep 1
    
    # 步骤 2: 启用扩展（多次尝试以确保成功）
    log "启用 Finder 扩展..."
    MAX_ATTEMPTS=3
    ATTEMPT=1
    ACTIVATION_SUCCESS=false
    
    while [ $ATTEMPT -le $MAX_ATTEMPTS ]; do
        log "  尝试 $ATTEMPT/$MAX_ATTEMPTS..."
        
        # 方法 1: 使用 pluginkit -e use
        if pluginkit -e use -i "$EXTENSION_ID" 2>/dev/null; then
            log "  ✓ 使用 pluginkit -e use 成功"
            ACTIVATION_SUCCESS=true
            break
        fi
        
        # 方法 2: 使用 pluginkit -e use -a（指定应用）
        if pluginkit -e use -a "$APP_PATH" -i "$EXTENSION_ID" 2>/dev/null; then
            log "  ✓ 使用 pluginkit -e use -a 成功"
            ACTIVATION_SUCCESS=true
            break
        fi
        
        # 等待后重试
        sleep 1
        ATTEMPT=$((ATTEMPT + 1))
    done
    
    # 步骤 3: 验证扩展是否已激活
    log "验证 Finder 扩展激活状态..."
    if pluginkit -m -p com.apple.FinderSync -i "$EXTENSION_ID" 2>/dev/null | grep -q "$EXTENSION_ID"; then
        log "  ✓ Finder 扩展已成功激活"
        ACTIVATION_SUCCESS=true
    else
        warn "  ✗ 无法验证 Finder 扩展激活状态"
    fi
    
    # 步骤 4: 重启 Finder 以加载扩展
    if [ "$ACTIVATION_SUCCESS" = true ]; then
        log "重启 Finder 以加载扩展..."
        killall Finder 2>/dev/null || true
        sleep 2
        
        # 验证 Finder 是否已重启并加载扩展
        if pgrep -x Finder > /dev/null; then
            log "  ✓ Finder 已重启"
        else
            warn "  ✗ Finder 重启可能失败"
        fi
        
        log "✓ Finder 扩展激活完成"
    else
        warn "✗ Finder 扩展激活失败，用户可能需要手动在系统偏好设置中启用"
        warn "  扩展路径: $EXTENSION_PATH"
        warn "  扩展 ID: $EXTENSION_ID"
    fi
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

# 4.1 在应用启动后再次确保 Finder 扩展被激活
log "在应用启动后再次确保 Finder 扩展激活..."
if [ -d "$EXTENSION_PATH" ]; then
    # 再次尝试启用扩展（应用启动后系统可能更愿意接受）
    pluginkit -e use -i "$EXTENSION_ID" 2>/dev/null && log "  ✓ 扩展已重新激活" || warn "  ✗ 扩展重新激活失败"
    
    # 验证扩展状态
    if pluginkit -m -p com.apple.FinderSync -i "$EXTENSION_ID" 2>/dev/null | grep -q "$EXTENSION_ID"; then
        log "  ✓ 扩展状态验证成功"
    fi
fi

# 尝试调用权限脚本（如果存在）
if [ -f "$SCRIPTS_DIR/simple_permissions.sh" ]; then
    log "执行权限脚本..."
    bash "$SCRIPTS_DIR/simple_permissions.sh" 2>/dev/null || warn "权限脚本执行失败"
fi

# 5. 等待一段时间让权限请求完成
sleep 2

# 6. 最终验证 Finder 扩展状态
log "最终验证 Finder 扩展状态..."
if pluginkit -m -p com.apple.FinderSync -i "$EXTENSION_ID" 2>/dev/null | grep -q "$EXTENSION_ID"; then
    log "✓ Finder 扩展已成功激活并运行"
else
    warn "✗ Finder 扩展可能未激活，用户可能需要手动在系统偏好设置中启用"
    warn "  可以在系统偏好设置 > 扩展 > Finder 扩展 中查找并启用"
fi

# 7. 终止应用（可选，如果需要）
# pkill -f "RightFlow" 2>/dev/null || true

log "安装后配置完成"
log "应用已添加到系统权限列表，请在系统偏好设置中手动启用所需权限"

exit 0




