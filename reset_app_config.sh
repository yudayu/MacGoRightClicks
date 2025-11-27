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
    
    # App Group 共享容器（包含所有子目录和 plist 文件）
    "$HOME_DIR/Library/Group Containers/group.32PM2B225A.MacGo.RightMenu"
    
    # 标准 UserDefaults（注意 Bundle ID 大小写）
    "$HOME_DIR/Library/Preferences/com.MacGo.RightClicks.plist"
    "$HOME_DIR/Library/Preferences/com.macgo.rightclicks.plist"  # 兼容旧版本
    
    # Finder 扩展 UserDefaults
    "$HOME_DIR/Library/Preferences/com.MacGo.RightClicks.FinderSyncExt.plist"
    
    # 缓存文件
    "$HOME_DIR/Library/Caches/MacGoLinkListCache.json"
    "$HOME_DIR/Library/Caches/MacGoImageCache"
)

# UserDefaults 域名列表（用于使用 defaults 命令清除）
USERDEFAULTS_DOMAINS=(
    "com.MacGo.RightClicks"
    "com.macgo.rightclicks"  # 兼容旧版本
    "com.MacGo.RightClicks.FinderSyncExt"
    "group.32PM2B225A.MacGo.RightMenu"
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

# 第一步：使用 defaults 命令清除 UserDefaults（清除内存缓存和数据库）
print_info "清除 UserDefaults 数据库..."
for domain in "${USERDEFAULTS_DOMAINS[@]}"; do
    # 直接尝试删除，不管域是否存在（删除不存在的域不会报错）
    if defaults delete "$domain" 2>/dev/null; then
        print_success "已清除 UserDefaults 域: $domain"
        ((deleted_count++))
    else
        # 检查域是否真的存在
        if defaults read "$domain" >/dev/null 2>&1; then
            # 域存在但删除失败，尝试强制删除
            print_warning "⚠️  域存在但删除失败，尝试强制删除: $domain"
            defaults delete "$domain" 2>/dev/null || true
            # 再次检查
            if ! defaults read "$domain" >/dev/null 2>&1; then
                print_success "已强制清除 UserDefaults 域: $domain"
                ((deleted_count++))
            else
                print_error "无法清除 UserDefaults 域: $domain（可能需要手动检查）"
                ((error_count++))
            fi
        else
            # 域不存在，这是正常的
            print_info "UserDefaults 域不存在（已清除或从未创建）: $domain"
        fi
    fi
done

# 第二步：删除文件系统中的配置文件
print_info "删除文件系统中的配置文件..."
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

# 第三步：确保 App Group 的 plist 文件被删除（即使目录已删除，也单独检查）
print_info "检查并删除 App Group plist 文件..."
APP_GROUP_PLIST="$HOME_DIR/Library/Group Containers/group.32PM2B225A.MacGo.RightMenu/Library/Preferences/group.32PM2B225A.MacGo.RightMenu.plist"
if [ -f "$APP_GROUP_PLIST" ]; then
    if rm -f "$APP_GROUP_PLIST" 2>/dev/null; then
        print_success "已删除 App Group plist: $APP_GROUP_PLIST"
        ((deleted_count++))
    else
        print_error "删除 App Group plist 失败: $APP_GROUP_PLIST"
        ((error_count++))
    fi
fi

# 第四步：清理空的父目录
print_info "清理空目录..."

# 清理 /Users/Shared/com.macgo.RightMenu（如果为空）
if [ -d "/Users/Shared/com.macgo.RightMenu" ]; then
    if [ -z "$(ls -A /Users/Shared/com.macgo.RightMenu 2>/dev/null)" ]; then
        rmdir "/Users/Shared/com.macgo.RightMenu" 2>/dev/null && print_success "已清理空目录: /Users/Shared/com.macgo.RightMenu" || true
    fi
fi

# 清理 App Group 的 Preferences 目录（如果为空）
APP_GROUP_PREFS_DIR="$HOME_DIR/Library/Group Containers/group.32PM2B225A.MacGo.RightMenu/Library/Preferences"
if [ -d "$APP_GROUP_PREFS_DIR" ]; then
    if [ -z "$(ls -A "$APP_GROUP_PREFS_DIR" 2>/dev/null)" ]; then
        rmdir "$APP_GROUP_PREFS_DIR" 2>/dev/null && print_success "已清理空目录: $APP_GROUP_PREFS_DIR" || true
    fi
fi

# 清理 App Group 的 Library 目录（如果为空）
APP_GROUP_LIB_DIR="$HOME_DIR/Library/Group Containers/group.32PM2B225A.MacGo.RightMenu/Library"
if [ -d "$APP_GROUP_LIB_DIR" ]; then
    if [ -z "$(ls -A "$APP_GROUP_LIB_DIR" 2>/dev/null)" ]; then
        rmdir "$APP_GROUP_LIB_DIR" 2>/dev/null && print_success "已清理空目录: $APP_GROUP_LIB_DIR" || true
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

# 第五步：验证 UserDefaults 已清除
print_info "验证 UserDefaults 清除结果..."
VERIFICATION_FAILED=0
for domain in "${USERDEFAULTS_DOMAINS[@]}"; do
    if defaults read "$domain" >/dev/null 2>&1; then
        print_warning "⚠️  UserDefaults 域仍有数据: $domain"
        # 尝试再次删除
        if defaults delete "$domain" 2>/dev/null; then
            print_success "已重新清除: $domain"
            ((deleted_count++))
        else
            print_error "无法清除 UserDefaults 域: $domain"
            ((VERIFICATION_FAILED++))
            ((error_count++))
        fi
    else
        print_success "✅ 已验证清除: $domain"
    fi
done

if [ $VERIFICATION_FAILED -eq 0 ]; then
    print_success "✅ 所有 UserDefaults 域已验证清除"
else
    print_warning "⚠️  有 $VERIFICATION_FAILED 个 UserDefaults 域验证失败"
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
print_info "  4. 所有 UserDefaults 配置已彻底清除（包括内存缓存）"
echo ""

# 第六步：验证文件删除结果
print_info "验证文件删除结果..."
REMAINING_FILES=0
for path in "${PATHS_TO_DELETE[@]}"; do
    if [ -e "$path" ]; then
        print_warning "⚠️  仍有残留文件: $path"
        ((REMAINING_FILES++))
    fi
done

# 额外检查 App Group plist 文件
APP_GROUP_PLIST="$HOME_DIR/Library/Group Containers/group.32PM2B225A.MacGo.RightMenu/Library/Preferences/group.32PM2B225A.MacGo.RightMenu.plist"
if [ -f "$APP_GROUP_PLIST" ]; then
    print_warning "⚠️  仍有残留文件: $APP_GROUP_PLIST"
    ((REMAINING_FILES++))
fi

if [ $REMAINING_FILES -eq 0 ]; then
    print_success "✅ 验证通过：所有配置文件已彻底删除"
else
    print_warning "⚠️  仍有 $REMAINING_FILES 个文件/目录未被删除，可能需要手动检查"
fi
echo ""






