#!/bin/bash

# RightFlow 安装前脚本
# 用于清理旧版本和检查系统要求

# 注意：不使用 set -e，因为某些非关键操作可能失败但不应该阻止安装完成
# 使用函数级别的错误处理来确保关键操作成功

# 配置变量
BUNDLE_ID="com.MacGo.RightClicks"
APP_NAMES=("RightFlow" "MacGo右键" "MacGoRightClicks")
LOG_FILE="/var/log/rightflow_install.log"

# 日志函数
log() {
    local message="$1"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "$timestamp - $message" >> "$LOG_FILE" 2>/dev/null || true
    echo "$timestamp - $message"
}

warn() {
    local message="$1"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "$timestamp - WARNING: $message" >> "$LOG_FILE" 2>/dev/null || true
    echo "WARNING: $message"
}

error() {
    local message="$1"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "$timestamp - ERROR: $message" >> "$LOG_FILE" 2>/dev/null || true
    echo "ERROR: $message" >&2
    exit 1
}

log "开始 RightFlow 预安装检查..."

# 确保日志文件可写
touch "$LOG_FILE" 2>/dev/null || true
chmod 644 "$LOG_FILE" 2>/dev/null || true

# 检测安装类型（新安装或升级）
INSTALL_TYPE_FILE="/tmp/rightflow_install_type.txt"
IS_UPGRADE=false
OLD_VERSION=""

# 定义可能的安装位置和应用名称
INSTALL_LOCATIONS=(
    "/Applications"
    "$HOME/Applications"
)

APP_PATHS=(
    "MacGo右键.app"
    "MacGoRightClicks.app"
    "RightFlow.app"
)

# 检测是否存在旧版本
log "检测安装类型..."
for install_location in "${INSTALL_LOCATIONS[@]}"; do
    for app_name in "${APP_PATHS[@]}"; do
        app_path="$install_location/$app_name"
        if [ -d "$app_path" ]; then
            IS_UPGRADE=true
            log "发现已安装的应用: $app_path"
            
            # 尝试读取旧版本号
            if [ -f "$app_path/Contents/Info.plist" ]; then
                OLD_VERSION=$(plutil -extract CFBundleShortVersionString raw "$app_path/Contents/Info.plist" 2>/dev/null || echo "未知版本")
                log "检测到旧版本: $OLD_VERSION"
            fi
            break 2  # 跳出两层循环
        fi
    done
done

# 将安装类型写入文件（供 build_pkg.sh 使用）
if [ "$IS_UPGRADE" = true ]; then
    echo "UPGRADE" > "$INSTALL_TYPE_FILE"
    echo "$OLD_VERSION" >> "$INSTALL_TYPE_FILE"
    log "安装类型: 升级（从 $OLD_VERSION）"
else
    echo "FRESH" > "$INSTALL_TYPE_FILE"
    log "安装类型: 新安装"
fi

# 动态生成欢迎页面信息文件（供 Distribution.xml 的 JavaScript 使用）
# 注意：在 pkg 安装时，preinstall.sh 无法直接修改 Resources 目录中的文件
# 但可以将信息写入临时文件，供后续使用
INSTALL_INFO_FILE="/tmp/rightflow_install_info.txt"
if [ "$IS_UPGRADE" = true ]; then
    if [ -n "$OLD_VERSION" ] && [ "$OLD_VERSION" != "" ] && [ "$OLD_VERSION" != "未知版本" ]; then
        echo "UPGRADE" > "$INSTALL_INFO_FILE"
        echo "$OLD_VERSION" >> "$INSTALL_INFO_FILE"
        log "安装信息已写入: 升级（从 $OLD_VERSION）"
    else
        echo "UPGRADE" > "$INSTALL_INFO_FILE"
        echo "" >> "$INSTALL_INFO_FILE"
        log "安装信息已写入: 升级（版本未知）"
    fi
else
    echo "FRESH" > "$INSTALL_INFO_FILE"
    echo "" >> "$INSTALL_INFO_FILE"
    log "安装信息已写入: 新安装"
fi

# 确保用户 Applications 目录存在（用户级安装需要）
USER_APPS_DIR="$HOME/Applications"
if [ ! -d "$USER_APPS_DIR" ]; then
    log "创建用户 Applications 目录: $USER_APPS_DIR"
    mkdir -p "$USER_APPS_DIR" || warn "无法创建用户 Applications 目录"
    # 设置适当的权限
    chmod 755 "$USER_APPS_DIR" 2>/dev/null || true
fi

# 检查系统版本
OS_VERSION=$(sw_vers -productVersion)
MIN_VERSION="12.4"

log "当前系统版本: $OS_VERSION"

# 版本比较函数
version_compare() {
    if [[ $1 == $2 ]]; then
        return 0
    fi
    local IFS=.
    local i ver1=($1) ver2=($2)
    for ((i=${#ver1[@]}; i<${#ver2[@]}; i++)); do
        ver1[i]=0
    done
    for ((i=0; i<${#ver1[@]}; i++)); do
        if [[ -z ${ver2[i]} ]]; then
            ver2[i]=0
        fi
        if ((10#${ver1[i]} > 10#${ver2[i]})); then
            return 1
        fi
        if ((10#${ver1[i]} < 10#${ver2[i]})); then
            return 2
        fi
    done
    return 0
}

# 检查系统版本是否满足要求
version_compare "$OS_VERSION" "$MIN_VERSION"
VERSION_CHECK_RESULT=$?
if [ $VERSION_CHECK_RESULT -eq 2 ]; then
    error "系统版本过低，需要 macOS $MIN_VERSION 或更高版本"
fi

log "系统版本检查通过"

# 检查架构
ARCH=$(uname -m)
log "系统架构: $ARCH"

if [[ "$ARCH" != "arm64" && "$ARCH" != "x86_64" ]]; then
    log "错误: 不支持的架构 $ARCH"
    exit 1
fi

# 函数：检查文件是否被占用
is_file_in_use() {
    local file_path="$1"
    if [ ! -e "$file_path" ]; then
        return 1  # 文件不存在，未被占用
    fi
    
    # 使用 lsof 检查是否有进程正在使用该文件
    if lsof "$file_path" >/dev/null 2>&1; then
        return 0  # 文件被占用
    fi
    
    # 检查目录下的所有文件
    if [ -d "$file_path" ]; then
        local in_use=false
        find "$file_path" -type f 2>/dev/null | while read -r subfile; do
            if lsof "$subfile" >/dev/null 2>&1; then
                in_use=true
            fi
        done
        if [ "$in_use" = true ]; then
            return 0  # 目录中有文件被占用
        fi
    fi
    
    return 1  # 文件未被占用
}

# 函数：强制停止应用并等待
force_stop_app() {
    local app_name="$1"
    log "强制停止应用: $app_name"
    
    # 检查应用是否在运行
    if ! pgrep -f "$app_name" >/dev/null 2>&1; then
        log "应用 $app_name 未运行，跳过停止操作"
        return 0
    fi
    
    # 发送 SIGTERM 信号（优雅退出）
    pkill -TERM -f "$app_name" 2>/dev/null || true
    sleep 2
    
    # 如果还在运行，发送 SIGKILL 信号（强制终止）
    if pgrep -f "$app_name" >/dev/null 2>&1; then
        log "应用仍在运行，发送强制终止信号..."
        pkill -9 -f "$app_name" 2>/dev/null || true
        sleep 2
    fi
    
    # 等待进程完全退出（最多等待 10 秒）
    local wait_count=0
    local max_wait=10
    while pgrep -f "$app_name" >/dev/null 2>&1 && [ $wait_count -lt $max_wait ]; do
        sleep 1
        wait_count=$((wait_count + 1))
    done
    
    if pgrep -f "$app_name" >/dev/null 2>&1; then
        warn "无法完全停止应用 $app_name（已等待 ${max_wait} 秒）"
        return 1
    else
        log "✓ 应用 $app_name 已完全停止"
        return 0
    fi
}

# 函数：安全删除应用
safe_remove_app() {
    local app_path="$1"
    local app_name=$(basename "$app_path")
    
    if [ ! -e "$app_path" ]; then
        log "应用不存在，跳过删除: $app_path"
        return 0
    fi
    
    log "准备删除应用: $app_path"
    
    # 首先禁用相关的 Finder 扩展
    if [ -d "$app_path/Contents/PlugIns" ]; then
        find "$app_path/Contents/PlugIns" -name "*.appex" -type d 2>/dev/null | while read -r extension; do
            if [ -n "$extension" ]; then
                log "禁用扩展: $extension"
                pluginkit -d "$extension" 2>/dev/null || true
            fi
        done
        sleep 1
    fi
    
    # 多次尝试删除，直到成功或达到最大尝试次数
    local max_attempts=5
    local attempt=1
    
    while [ $attempt -le $max_attempts ]; do
        # 检查文件是否被占用
        if is_file_in_use "$app_path"; then
            log "尝试 $attempt/$max_attempts: 文件仍被占用，等待释放..."
            
            # 列出占用文件的进程
            lsof "$app_path" 2>/dev/null | tail -n +2 | awk '{print $2}' | sort -u | while read -r pid; do
                if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
                    log "  发现占用进程 PID: $pid，尝试终止..."
                    kill -TERM "$pid" 2>/dev/null || true
                fi
            done
            
            sleep 2
            attempt=$((attempt + 1))
            continue
        fi
        
        # 尝试删除
        if rm -rf "$app_path" 2>/dev/null; then
            # 同步文件系统，确保删除操作完成
            sync
            sleep 1
            
            # 验证删除是否成功
            if [ ! -e "$app_path" ]; then
                log "✓ 成功删除应用: $app_path"
                return 0
            else
                log "警告: 删除操作完成但文件仍存在，继续尝试..."
            fi
        else
            log "警告: 删除操作失败，继续尝试..."
        fi
        
        sleep 2
        attempt=$((attempt + 1))
    done
    
    # 如果所有尝试都失败，记录错误但不退出（让安装继续）
    log "错误: 无法删除应用 $app_path（已尝试 $max_attempts 次）"
    log "这可能导致安装失败，建议手动删除后重试"
    return 1
}

# 停止可能运行的应用实例
log "停止现有应用实例..."
for app_name in "${APP_NAMES[@]}"; do
    force_stop_app "$app_name" || warn "停止应用 $app_name 时出现问题"
done

# 停止可能使用应用的 Finder 和其他系统进程
log "停止可能占用文件的系统进程..."
# 终止可能正在访问应用的 Finder 窗口
pkill -9 -f "Finder.*RightFlow" 2>/dev/null || true
pkill -9 -f "Finder.*MacGo" 2>/dev/null || true
sleep 1

# 禁用旧的 Finder 扩展（在删除应用之前）
log "禁用旧的 Finder 扩展..."
pluginkit -m -p com.apple.FinderSync -A 2>/dev/null | grep -i "rightflow\|macgo" | while read -r extension; do
    if [ -n "$extension" ]; then
        log "禁用旧扩展: $extension"
        pluginkit -d "$extension" 2>/dev/null || true
    fi
done
sleep 1

# 清理可能存在的旧版本
log "清理旧版本文件..."

# 注意：INSTALL_LOCATIONS 和 APP_PATHS 已在文件开头定义（第49-58行）

# 安全删除旧版本应用
for install_location in "${INSTALL_LOCATIONS[@]}"; do
    for app_name in "${APP_PATHS[@]}"; do
        app_path="$install_location/$app_name"
        safe_remove_app "$app_path" || warn "删除应用 $app_path 时出现问题"
    done
done

# 删除用户数据（可选，保留用户设置）
# rm -rf "$HOME/Library/Application Support/com.MacGo.RightClicks" 2>/dev/null || true
# rm -rf "$HOME/Library/Preferences/com.MacGo.RightClicks.plist" 2>/dev/null || true

# 删除旧的启动项
rm -f "/Library/LaunchAgents/com.MacGo.RightClicks.plist" 2>/dev/null || true
rm -f "/Library/LaunchAgents/com.MacGo.右键.plist" 2>/dev/null || true

# 清理 Launch Services 数据库缓存（强制系统忘记旧应用）
log "清理 Launch Services 数据库缓存..."
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -kill -r -domain local -domain system -domain user 2>/dev/null || true
sleep 1

# 清理 Finder 图标缓存
log "清理 Finder 图标缓存..."
# 删除 Finder 的图标缓存数据库
rm -rf "$HOME/Library/Caches/com.apple.iconservices.store" 2>/dev/null || true
rm -rf "$HOME/Library/Caches/com.apple.iconservices" 2>/dev/null || true
# 清理 Finder 的缓存
rm -rf "$HOME/Library/Caches/com.apple.finder" 2>/dev/null || true

# 重启 Finder 以释放所有文件句柄和缓存
log "重启 Finder 以释放文件句柄..."
killall Finder 2>/dev/null || true
sleep 2

# 确保 Finder 已重启
if ! pgrep -x Finder >/dev/null 2>&1; then
    log "Finder 未自动重启，手动启动..."
    open -a Finder 2>/dev/null || true
    sleep 2
fi

# 最终同步文件系统，确保所有删除操作完成
log "同步文件系统..."
sync
sleep 2

# 最终验证：确保应用目录完全不存在
log "最终验证应用是否已完全删除..."
for install_location in "${INSTALL_LOCATIONS[@]}"; do
    for app_name in "${APP_PATHS[@]}"; do
        app_path="$install_location/$app_name"
        if [ -e "$app_path" ]; then
            warn "应用仍存在: $app_path"
            log "尝试最后一次强制删除..."
            
            # 使用 chflags 移除保护标志
            chflags -R nouchg "$app_path" 2>/dev/null || true
            chflags -R noschg "$app_path" 2>/dev/null || true
            
            # 强制删除
            rm -rf "$app_path" 2>/dev/null || true
            sync
            sleep 1
            
            # 再次检查
            if [ -e "$app_path" ]; then
                error "无法删除应用 $app_path，请手动删除后重试安装"
            else
                log "✓ 应用已成功删除: $app_path"
            fi
        else
            log "✓ 确认应用已删除: $app_path"
        fi
    done
done

# 检查磁盘空间
log "检查磁盘空间..."
AVAILABLE_SPACE_RAW=$(df -k / | awk 'NR==2 {print $4}')
REQUIRED_SPACE_KB=$((1024 * 1024 * 1024))  # 1GB in KB

if [ -n "$AVAILABLE_SPACE_RAW" ] && [ "$AVAILABLE_SPACE_RAW" -lt "$REQUIRED_SPACE_KB" ]; then
    AVAILABLE_SPACE_GB=$((AVAILABLE_SPACE_RAW / 1024 / 1024))
    warn "可用磁盘空间不足，当前: ${AVAILABLE_SPACE_GB}GB，需要至少 1GB"
else
    log "✓ 磁盘空间充足"
fi

log "预安装检查完成"
exit 0
