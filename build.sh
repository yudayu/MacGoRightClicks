#!/bin/bash

# RightFlow 构建脚本
# 调用 buildPKG 目录中的构建脚本

set -e

# 获取脚本目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_PKG_DIR="$SCRIPT_DIR/buildPKG"

# 颜色输出
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

log() {
    echo -e "${GREEN}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} $1"
}

info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

# 检查 buildPKG 目录是否存在
if [ ! -d "$BUILD_PKG_DIR" ]; then
    echo "错误: 找不到 buildPKG 目录"
    exit 1
fi

# 检查构建脚本是否存在
if [ ! -f "$BUILD_PKG_DIR/build_pkg.sh" ]; then
    echo "错误: 找不到 build_pkg.sh 脚本"
    exit 1
fi

log "开始构建 RightFlow..."
info "使用 buildPKG 目录中的构建脚本"

# 调用构建脚本
cd "$BUILD_PKG_DIR"
chmod +x build_pkg.sh
./build_pkg.sh

log "构建完成！"

