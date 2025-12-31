#!/bin/bash
# RightFlow postinstall
# 职责：
# 1. 记录日志
# 2. 注册 Finder 扩展
# 3. 尝试启动 App（非保证）

set +e

APP_NAME="RightFlow"
APP_PATH="/Applications/RightFlow.app"
EXTENSION_ID="com.MacGo.RightClicks.FinderSyncExt"
EXTENSION_PATH="$APP_PATH/Contents/PlugIns/FinderSyncExt.appex"

LOG_FILE="/tmp/rightflow_postinstall.log"

log() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') $1" | tee -a "$LOG_FILE"
}

log "=== RightFlow postinstall start ==="
log "Running as: $(whoami)"

# 1. 验证 App 是否存在
if [ ! -d "$APP_PATH" ]; then
  log "App not found at $APP_PATH, abort postinstall early"
  exit 0
fi

# 2. 确保可执行权限（防御性）
chmod +x "$APP_PATH/Contents/MacOS/$APP_NAME" 2>/dev/null || true

# 3. 注册 Finder 扩展（仅注册，不启用）
if [ -d "$EXTENSION_PATH" ]; then
  log "Registering Finder extension"
  pluginkit -a "$EXTENSION_PATH" >/dev/null 2>&1 || true
else
  log "Finder extension not found, skipping"
fi

# 4. 尝试打开 App（仅在从 app 内部升级时）
# 检查是否是从 app 内部发起的升级安装
UPGRADE_FLAG="/tmp/rightflow_internal_upgrade.flag"

# 先读取标识，然后立即清空（避免重复判断）
if [ -f "$UPGRADE_FLAG" ]; then
  log "Detected internal upgrade, will launch app"
  log "Flag file exists: $UPGRADE_FLAG"
  
  # 立即删除标识文件，避免下次安装时误判
  # 使用绝对路径和强制删除，确保删除成功
  if rm -f "$UPGRADE_FLAG" 2>/dev/null; then
    log "Flag file deleted successfully"
  else
    log "WARNING: Failed to delete flag file, trying with sudo"
    # 如果删除失败，尝试使用 sudo（postinstall 以 root 运行，应该能删除）
    sudo rm -f "$UPGRADE_FLAG" 2>/dev/null && log "Flag file deleted with sudo" || log "ERROR: Still failed to delete flag file"
  fi
  
  # 验证文件是否真的被删除
  if [ -f "$UPGRADE_FLAG" ]; then
    log "WARNING: Flag file still exists after deletion attempt"
  else
    log "Confirmed: Flag file has been removed"
  fi
  
  CURRENT_USER=$(stat -f "%Su" /dev/console 2>/dev/null)
  log "Current user detected: $CURRENT_USER"
  
  if [ -n "$CURRENT_USER" ] && [ "$CURRENT_USER" != "root" ]; then
    log "Attempting to open app for user: $CURRENT_USER"
    if sudo -u "$CURRENT_USER" open "$APP_PATH" >/dev/null 2>&1; then
      log "App opened successfully"
      
      # 等待一小段时间，确保 app 已启动
      sleep 1
      
      # 自动关闭安装程序（仅在升级安装时）
      log "Attempting to close installer..."
      if pgrep -x "Installer" > /dev/null 2>&1; then
        log "Installer process found, closing it..."
        # 使用 killall 关闭 Installer（优雅关闭）
        killall "Installer" 2>/dev/null && log "Installer closed successfully" || log "WARNING: Failed to close Installer"
      else
        log "Installer process not found, may have already closed"
      fi
    else
      log "WARNING: Failed to open app (non-fatal)"
    fi
  else
    log "No active user session, skip auto-launch"
  fi
else
  log "Not an internal upgrade, skip auto-launch"
  log "Flag file not found: $UPGRADE_FLAG"
fi

log "=== RightFlow postinstall finished ==="
exit 0