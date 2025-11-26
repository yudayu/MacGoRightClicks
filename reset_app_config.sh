#!/bin/bash

# =============================================================================
# MacGo 右键菜单 - 重置应用配置脚本
# 功能：删除所有配置文件和目录，使应用可以重新初始化
# =============================================================================

set -e  # 遇到错误立即退出

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 打印带颜色的消息
print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# 获取用户主目录
HOME_DIR="${HOME}"
if [ -z "$HOME_DIR" ]; then
    HOME_DIR=$(eval echo ~$USER)
fi

# 定义要删除的路径
PATHS_TO_DELETE=(
    # 独立版本激活数据
    "/Users/Shared/com.macgo.RightMenu/activation.data"
    "/Users/Shared/com.macgo.RightMenu"
    
    # App Group 共享容器（包含所有子目录）
    "$HOME_DIR/Library/Group Containers/group.32PM2B225A.MacGo.RightMenu"
    
    # 标准 UserDefaults
    "$HOME_DIR/Library/Preferences/com.macgo.rightclicks.plist"
    
    # Finder 扩展 UserDefaults
    "$HOME_DIR/Library/Preferences/com.MacGo.RightClicks.FinderSyncExt.plist"
    
    # 缓存文件
    "$HOME_DIR/Library/Caches/MacGoLinkListCache.json"
    "$HOME_DIR/Library/Caches/MacGoImageCache"
)

# 显示将要删除的路径
echo "=========================================="
echo "  MacGo 右键菜单 - 重置应用配置"
echo "=========================================="
echo ""
print_warning "以下文件和目录将被删除："
echo ""

for path in "${PATHS_TO_DELETE[@]}"; do
    if [ -e "$path" ]; then
        if [ -d "$path" ]; then
            echo "  📁 $path"
        else
            echo "  📄 $path"
        fi
    fi
done

echo ""
print_warning "注意：此操作将删除所有应用配置、激活信息、试用期数据、"
print_warning "      自定义设置、图标、脚本和日志文件！"
echo ""

# 确认操作
read -p "是否继续？(y/N): " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    print_info "操作已取消"
    exit 0
fi

echo ""
print_info "开始删除配置文件..."

# 删除计数器
deleted_count=0
error_count=0

# 遍历删除
for path in "${PATHS_TO_DELETE[@]}"; do
    if [ -e "$path" ]; then
        if [ -d "$path" ]; then
            # 删除目录
            if rm -rf "$path" 2>/dev/null; then
                print_success "已删除目录: $path"
                ((deleted_count++))
            else
                print_error "删除目录失败: $path"
                ((error_count++))
            fi
        else
            # 删除文件
            if rm -f "$path" 2>/dev/null; then
                print_success "已删除文件: $path"
                ((deleted_count++))
            else
                print_error "删除文件失败: $path"
                ((error_count++))
            fi
        fi
    else
        print_info "路径不存在，跳过: $path"
    fi
done

# 清理空的父目录
print_info "清理空目录..."

# 清理 /Users/Shared/com.macgo.RightMenu（如果为空）
if [ -d "/Users/Shared/com.macgo.RightMenu" ]; then
    if [ -z "$(ls -A /Users/Shared/com.macgo.RightMenu 2>/dev/null)" ]; then
        rmdir "/Users/Shared/com.macgo.RightMenu" 2>/dev/null && print_success "已清理空目录: /Users/Shared/com.macgo.RightMenu" || true
    fi
fi

# 清理 Group Containers 目录（如果为空）
GROUP_CONTAINERS_DIR="$HOME_DIR/Library/Group Containers"
if [ -d "$GROUP_CONTAINERS_DIR" ]; then
    if [ -z "$(ls -A "$GROUP_CONTAINERS_DIR" 2>/dev/null)" ]; then
        rmdir "$GROUP_CONTAINERS_DIR" 2>/dev/null && print_success "已清理空目录: $GROUP_CONTAINERS_DIR" || true
    fi
fi

# 清理 Caches 目录中的空目录
CACHES_DIR="$HOME_DIR/Library/Caches"
if [ -d "$CACHES_DIR/MacGoImageCache" ]; then
    if [ -z "$(ls -A "$CACHES_DIR/MacGoImageCache" 2>/dev/null)" ]; then
        rmdir "$CACHES_DIR/MacGoImageCache" 2>/dev/null && print_success "已清理空目录: $CACHES_DIR/MacGoImageCache" || true
    fi
fi

echo ""
echo "=========================================="
if [ $error_count -eq 0 ]; then
    print_success "重置完成！"
    echo ""
    print_info "已删除 $deleted_count 个项目"
    print_info "现在可以重新启动应用进行初始化"
else
    print_warning "重置完成，但有 $error_count 个错误"
    print_info "已删除 $deleted_count 个项目"
fi
echo "=========================================="
echo ""
print_info "提示："
print_info "  1. 重启应用以重新初始化"
print_info "  2. 如果应用正在运行，请先退出应用"
print_info "  3. 重新启动后，应用将恢复到初始状态"
echo ""



