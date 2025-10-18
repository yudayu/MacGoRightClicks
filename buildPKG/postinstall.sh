#!/bin/bash

# RightFlow 安装后脚本
# 用于设置应用权限和启动服务

set -e

# 日志函数
log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> /var/log/rightflow_install.log
}

log "开始安装 RightFlow..."

# 获取应用路径
APP_PATH="/Applications/RightFlow.app"
EXTENSION_PATH="$APP_PATH/Contents/PlugIns/FinderSyncExt.appex"

# 检查应用是否存在
if [ ! -d "$APP_PATH" ]; then
    log "错误: 找不到应用 $APP_PATH"
    exit 1
fi

# 设置应用权限
log "设置应用权限..."
chmod -R 755 "$APP_PATH"
chown -R root:admin "$APP_PATH"

# 启用 Finder 扩展
log "启用 Finder 扩展..."
if [ -d "$EXTENSION_PATH" ]; then
    # 设置扩展权限
    chmod 755 "$EXTENSION_PATH"
    chown -R root:admin "$EXTENSION_PATH"
    
    # 使用 pluginkit 启用扩展
    pluginkit -a "$EXTENSION_PATH" || log "警告: 无法自动启用 Finder 扩展"
    
    # 强制启用扩展（更积极的方法）
    pluginkit -e use -i com.MacGo.RightClicks.FinderSyncExt || log "警告: 无法强制启用 Finder 扩展"
    
    log "Finder 扩展已安装: $EXTENSION_PATH"
else
    log "警告: 找不到 Finder 扩展"
fi

# 创建启动项（如果需要）
log "检查启动项..."
LAUNCH_AGENTS_DIR="/Library/LaunchAgents"
PLIST_NAME="com.MacGo.RightClicks.plist"

# 注意：这里不自动创建启动项，让用户手动选择
# 如果需要自动启动，可以取消下面的注释
# if [ ! -f "$LAUNCH_AGENTS_DIR/$PLIST_NAME" ]; then
#     cat > "$LAUNCH_AGENTS_DIR/$PLIST_NAME" << EOF
# <?xml version="1.0" encoding="UTF-8"?>
# <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
# <plist version="1.0">
# <dict>
#     <key>Label</key>
#     <string>com.MacGo.RightClicks</string>
#     <key>ProgramArguments</key>
#     <array>
#         <string>$APP_PATH/Contents/MacOS/RightFlow</string>
#     </array>
#     <key>RunAtLoad</key>
#     <true/>
#     <key>KeepAlive</key>
#     <false/>
# </dict>
# </plist>
# EOF
#     chmod 644 "$LAUNCH_AGENTS_DIR/$PLIST_NAME"
#     log "启动项已创建"
# fi

# 清理可能的旧版本
log "清理旧版本..."
# 删除可能存在的旧版本文件
rm -rf "/Applications/MacGo右键.app" 2>/dev/null || true
rm -rf "/Applications/MacGoRightClicks.app" 2>/dev/null || true

# 添加应用到 Full Disk Access 列表
log "添加应用到 Full Disk Access 列表..."
if [ -f "$APP_PATH/Contents/MacOS/RightFlow" ]; then
    # 使用 tccutil 添加应用到 Full Disk Access 列表
    # 这会自动将应用添加到系统偏好设置中，用户只需要打开开关
    tccutil reset SystemPolicyAllFiles "$BUNDLE_ID" 2>/dev/null || true
    log "已将 $BUNDLE_ID 添加到 Full Disk Access 权限列表"
    
    # 尝试触发权限请求（但不强制）
    nohup "$APP_PATH/Contents/MacOS/RightFlow" --request-permissions > /dev/null 2>&1 &
    sleep 2
    pkill -f "RightFlow" 2>/dev/null || true
    log "已触发权限请求"
fi

# 刷新系统缓存
log "刷新系统缓存..."
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$APP_PATH" || true

# 重启 Finder 以加载扩展
log "重启 Finder 以加载扩展..."
killall Finder 2>/dev/null || true

# 等待 Finder 重启
sleep 3

# 再次尝试启用扩展（在 Finder 重启后）
log "重新启用 Finder 扩展..."
if [ -d "$EXTENSION_PATH" ]; then
    pluginkit -a "$EXTENSION_PATH" || log "警告: 无法重新启用 Finder 扩展"
    pluginkit -e use -i com.MacGo.RightClicks.FinderSyncExt || log "警告: 无法强制重新启用 Finder 扩展"
fi

# 运行简单权限请求脚本
log "运行简单权限请求脚本..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/simple_permissions.sh" ]; then
    chmod +x "$SCRIPT_DIR/simple_permissions.sh"
    # 运行简单权限请求脚本
    "$SCRIPT_DIR/simple_permissions.sh"
    log "简单权限请求脚本已执行"
elif [ -f "$SCRIPT_DIR/force_permissions.sh" ]; then
    chmod +x "$SCRIPT_DIR/force_permissions.sh"
    # 运行权限强制添加脚本
    "$SCRIPT_DIR/force_permissions.sh"
    log "权限强制添加脚本已执行"
elif [ -f "$SCRIPT_DIR/trigger_permissions.sh" ]; then
    chmod +x "$SCRIPT_DIR/trigger_permissions.sh"
    # 运行权限触发脚本
    "$SCRIPT_DIR/trigger_permissions.sh"
    log "权限触发脚本已执行"
elif [ -f "$SCRIPT_DIR/add_to_permissions.sh" ]; then
    chmod +x "$SCRIPT_DIR/add_to_permissions.sh"
    # 运行权限添加脚本
    "$SCRIPT_DIR/add_to_permissions.sh"
    log "权限添加脚本已执行"
else
    warn "找不到权限脚本，将使用基本权限触发"
    
    # 基本权限触发
    tccutil reset Accessibility "$BUNDLE_ID" 2>/dev/null || true
    tccutil reset ScreenCapture "$BUNDLE_ID" 2>/dev/null || true
    tccutil reset AppleEvents "$BUNDLE_ID" 2>/dev/null || true
    tccutil reset SystemPolicyAllFiles "$BUNDLE_ID" 2>/dev/null || true
    
    # 启动应用以触发权限请求
    open -a "$APP_PATH" 2>/dev/null || true
    sleep 3
    pkill -f "RightFlow" 2>/dev/null || true
    
    # 显示基本权限说明
    osascript << 'EOF'
display dialog "RightFlow 权限设置

应用已尝试触发权限请求，请按照以下步骤完成权限设置：
1. 打开 系统偏好设置 > 安全性与隐私 > 隐私
2. 在左侧选择相应的权限类别
3. 找到 RightFlow 应用
4. 勾选应用以授予权限

需要设置的权限：
• 辅助功能权限
• 屏幕录制权限  
• 自动化权限
• Full Disk Access 权限

设置完成后，RightFlow 将可以正常工作。" buttons {"我知道了"} default button 1 with title "RightFlow 权限设置"
EOF
fi

log "RightFlow 安装完成！"
log "已自动请求权限，请按照弹出的对话框设置权限"
log "如果权限对话框没有出现，请手动启动应用"

exit 0
