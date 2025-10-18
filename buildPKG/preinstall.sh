#!/bin/bash

# RightFlow 安装前脚本
# 用于清理旧版本和检查系统要求

set -e

# 日志函数
log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> /var/log/rightflow_install.log
}

log "开始 RightFlow 预安装检查..."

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
if [ $? -eq 2 ]; then
    log "错误: 系统版本过低，需要 macOS $MIN_VERSION 或更高版本"
    exit 1
fi

log "系统版本检查通过"

# 检查架构
ARCH=$(uname -m)
log "系统架构: $ARCH"

if [[ "$ARCH" != "arm64" && "$ARCH" != "x86_64" ]]; then
    log "错误: 不支持的架构 $ARCH"
    exit 1
fi

# 停止可能运行的应用实例
log "停止现有应用实例..."
pkill -f "RightFlow" 2>/dev/null || true
pkill -f "MacGo右键" 2>/dev/null || true
pkill -f "MacGoRightClicks" 2>/dev/null || true

# 等待进程完全退出
sleep 2

# 清理可能存在的旧版本
log "清理旧版本文件..."

# 删除旧版本应用
rm -rf "/Applications/MacGo右键.app" 2>/dev/null || true
rm -rf "/Applications/MacGoRightClicks.app" 2>/dev/null || true
rm -rf "/Applications/RightFlow.app" 2>/dev/null || true

# 删除用户数据（可选，保留用户设置）
# rm -rf "$HOME/Library/Application Support/com.MacGo.RightClicks" 2>/dev/null || true
# rm -rf "$HOME/Library/Preferences/com.MacGo.RightClicks.plist" 2>/dev/null || true

# 删除旧的启动项
rm -f "/Library/LaunchAgents/com.MacGo.RightClicks.plist" 2>/dev/null || true
rm -f "/Library/LaunchAgents/com.MacGo.右键.plist" 2>/dev/null || true

# 禁用旧的 Finder 扩展
log "禁用旧的 Finder 扩展..."
pluginkit -m -p com.apple.FinderSync -A | grep -i "rightflow\|macgo" | while read extension; do
    if [ -n "$extension" ]; then
        pluginkit -d "$extension" 2>/dev/null || true
        log "已禁用旧扩展: $extension"
    fi
done

# 检查磁盘空间
AVAILABLE_SPACE=$(df -h / | awk 'NR==2 {print $4}' | sed 's/Gi//')
REQUIRED_SPACE=1

if [ "$AVAILABLE_SPACE" -lt "$REQUIRED_SPACE" ]; then
    log "警告: 可用磁盘空间不足，需要至少 ${REQUIRED_SPACE}GB"
fi

log "预安装检查完成"
exit 0
