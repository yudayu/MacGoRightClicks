#!/bin/bash

# RightFlow PKG 构建脚本
# 用于创建 macOS 安装包

set -e

# 配置变量
PROJECT_NAME="RightFlow"
BUNDLE_ID="com.MacGo.RightClicks"
DEVELOPMENT_TEAM="32PM2B225A"

# 版本信息将从应用中动态读取
VERSION=""
BUILD_NUMBER=""

# 签名配置
SIGNING_IDENTITY="Developer ID Installer: Guangzhou Huamai Digital Technology Co.,Ltd (32PM2B225A)"  # 手动指定证书名称
SIGN_PACKAGE=true     # 设置为 false 可禁用签名

# 公证配置
NOTARIZE_PACKAGE=true  # 设置为 false 可禁用公证
APPLE_ID="jhask@qq.com"           # 你的 Apple ID 邮箱
APP_PASSWORD="udxj-bgxv-vutz-kjfr"       # 应用专用密码（从 appleid.apple.com 生成）
TEAM_ID="32PM2B225A"  # 你的开发团队 ID

# 路径配置
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
BUILD_DIR="$PROJECT_ROOT/build"
PKG_DIR="$BUILD_DIR/pkg"
APP_DIR="$BUILD_DIR/app"
DIST_DIR="$PROJECT_ROOT/dist"

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 日志函数
log() {
    echo -e "${GREEN}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} $1"
}

warn() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
    exit 1
}

# 从应用中读取版本信息
read_version_info() {
    log "从应用中读取版本信息..."
    
    # 检查外部应用路径
    EXTERNAL_APP_PATH="$SCRIPT_DIR/RightFlow.app"
    
    if [ ! -d "$EXTERNAL_APP_PATH" ]; then
        error "找不到外部应用: $EXTERNAL_APP_PATH"
        error "请将编译好的 RightFlow.app 放在 buildPKG 目录下"
    fi
    
    # 读取 Info.plist 中的版本信息
    INFO_PLIST="$EXTERNAL_APP_PATH/Contents/Info.plist"
    
    if [ ! -f "$INFO_PLIST" ]; then
        error "找不到应用的 Info.plist 文件: $INFO_PLIST"
    fi
    
    # 读取版本号
    VERSION=$(plutil -extract CFBundleShortVersionString raw "$INFO_PLIST" 2>/dev/null || echo "1.0.0")
    BUILD_NUMBER=$(plutil -extract CFBundleVersion raw "$INFO_PLIST" 2>/dev/null || echo "1")
    
    # 验证版本信息
    if [ -z "$VERSION" ] || [ "$VERSION" = "null" ]; then
        warn "无法读取版本号，使用默认值: 1.0.0"
        VERSION="1.0.0"
    fi
    
    if [ -z "$BUILD_NUMBER" ] || [ "$BUILD_NUMBER" = "null" ]; then
        warn "无法读取构建号，使用默认值: 1"
        BUILD_NUMBER="1"
    fi
    
    log "应用版本信息:"
    log "  版本号: $VERSION"
    log "  构建号: $BUILD_NUMBER"
    log "  包标识: $BUNDLE_ID"
}

# 检测安装类型（新安装或升级）
detect_install_type() {
    log "检测安装类型..."
    
    INSTALL_TYPE_FILE="/tmp/rightflow_install_type.txt"
    INSTALL_TYPE="FRESH"
    OLD_VERSION=""
    
    # 检查是否有预安装脚本记录的安装类型
    if [ -f "$INSTALL_TYPE_FILE" ]; then
        INSTALL_TYPE=$(head -1 "$INSTALL_TYPE_FILE" 2>/dev/null || echo "FRESH")
        OLD_VERSION=$(sed -n '2p' "$INSTALL_TYPE_FILE" 2>/dev/null || echo "")
        log "从预安装脚本读取安装类型: $INSTALL_TYPE"
        if [ -n "$OLD_VERSION" ] && [ "$OLD_VERSION" != "" ]; then
            log "旧版本: $OLD_VERSION"
        fi
    else
        # 直接检测系统中是否存在旧版本
        POSSIBLE_PATHS=(
            "/Applications/RightFlow.app"
            "/Applications/MacGoRightClicks.app"
            "/Applications/MacGo右键.app"
            "$HOME/Applications/RightFlow.app"
            "$HOME/Applications/MacGoRightClicks.app"
            "$HOME/Applications/MacGo右键.app"
        )
        
        for app_path in "${POSSIBLE_PATHS[@]}"; do
            if [ -d "$app_path" ]; then
                INSTALL_TYPE="UPGRADE"
                log "检测到已安装的应用: $app_path"
                
                # 读取旧版本号
                if [ -f "$app_path/Contents/Info.plist" ]; then
                    OLD_VERSION=$(plutil -extract CFBundleShortVersionString raw "$app_path/Contents/Info.plist" 2>/dev/null || echo "未知版本")
                    log "检测到旧版本: $OLD_VERSION"
                fi
                break
            fi
        done
    fi
    
    if [ "$INSTALL_TYPE" = "UPGRADE" ]; then
        log "安装类型: 升级"
        if [ -n "$OLD_VERSION" ] && [ "$OLD_VERSION" != "" ]; then
            log "  从版本 $OLD_VERSION 升级到 $VERSION"
        else
            log "  升级到版本 $VERSION"
        fi
    else
        log "安装类型: 新安装"
    fi
    
    # 导出变量供其他函数使用
    export INSTALL_TYPE
    export OLD_VERSION
}

# 检测可用的签名证书
detect_signing_identity() {
    if [ "$SIGN_PACKAGE" = false ]; then
        log "跳过签名（已禁用）"
        return
    fi
    
    # 如果已经手动指定了证书，验证其可用性
    if [ -n "$SIGNING_IDENTITY" ]; then
        log "使用手动指定的证书: $SIGNING_IDENTITY"
        
        # 验证证书是否存在
        if security find-certificate -a -c "Developer ID Installer" | grep -q "$SIGNING_IDENTITY"; then
            log "✅ 证书验证成功"
        else
            warn "❌ 指定的证书不存在或不可用: $SIGNING_IDENTITY"
            SIGNING_IDENTITY=""
        fi
    fi
    
    # 如果没有指定证书或证书不可用，自动检测
    if [ -z "$SIGNING_IDENTITY" ]; then
        log "自动检测可用的签名证书..."
        
        # 优先查找 Developer ID Installer 证书
        local installer_certs=$(security find-identity -v -p codesigning | grep "Developer ID Installer")
        
        if [ -n "$installer_certs" ]; then
            log "找到 Developer ID Installer 证书:"
            echo "$installer_certs" | while IFS= read -r line; do
                local cert_name=$(echo "$line" | sed 's/.*"\(.*\)".*/\1/')
                log "  - $cert_name"
            done
            
            # 优先选择包含 "MacGo" 或 "RightFlow" 的证书，否则选择第一个
            SIGNING_IDENTITY=$(echo "$installer_certs" | grep -i "macgo\|rightflow" | head -1 | sed 's/.*"\(.*\)".*/\1/')
            
            if [ -z "$SIGNING_IDENTITY" ]; then
                # 如果没有找到相关的证书，选择第一个 Developer ID Installer 证书
                SIGNING_IDENTITY=$(echo "$installer_certs" | head -1 | sed 's/.*"\(.*\)".*/\1/')
            fi
            
            log "自动选择 Developer ID Installer 证书: $SIGNING_IDENTITY"
        else
            # 如果没有找到 Developer ID Installer 证书，禁用签名
            warn "未找到 Developer ID Installer 证书，PKG 签名需要 Developer ID Installer 证书"
            warn "将创建未签名的安装包"
            SIGN_PACKAGE=false
            return
        fi
    fi
}

# 检查依赖
check_dependencies() {
    log "检查构建依赖..."
    
    # 检查 Xcode 命令行工具
    if ! command -v xcodebuild &> /dev/null; then
        error "未找到 xcodebuild，请安装 Xcode 命令行工具"
    fi
    
    # 检查 pkgbuild
    if ! command -v pkgbuild &> /dev/null; then
        error "未找到 pkgbuild 命令"
    fi
    
    # 检查 productbuild
    if ! command -v productbuild &> /dev/null; then
        error "未找到 productbuild 命令"
    fi
    
    log "依赖检查通过"
}

# 清理构建目录
clean_build() {
    log "清理构建目录..."
    rm -rf "$BUILD_DIR"
    mkdir -p "$BUILD_DIR" "$PKG_DIR" "$APP_DIR" "$DIST_DIR"
}

# 复制外部提供的应用
copy_external_app() {
    log "开始复制外部提供的应用..."
    
    # 检查外部应用路径
    EXTERNAL_APP_PATH="$SCRIPT_DIR/RightFlow.app"
    
    if [ ! -d "$EXTERNAL_APP_PATH" ]; then
        error "找不到外部应用: $EXTERNAL_APP_PATH"
        error "请将编译好的 RightFlow.app 放在 buildPKG 目录下"
        error "或者修改 EXTERNAL_APP_PATH 变量指向正确的应用路径"
    fi
    
    log "找到外部应用: $EXTERNAL_APP_PATH"
    
    # 验证应用结构
    if [ ! -f "$EXTERNAL_APP_PATH/Contents/MacOS/RightFlow" ]; then
        error "应用结构不正确，缺少可执行文件"
    fi
    
    # 检查应用架构
    log "检查应用架构..."
    APP_ARCH=$(lipo -info "$EXTERNAL_APP_PATH/Contents/MacOS/RightFlow" 2>/dev/null || echo "unknown")
    log "应用架构: $APP_ARCH"
    
    # 复制应用到目标目录
    log "复制应用到目标目录..."
    cp -R "$EXTERNAL_APP_PATH" "$APP_DIR/"
    
    log "外部应用复制完成: $APP_DIR/RightFlow.app"
}

# 创建安装脚本
create_install_scripts() {
    log "准备安装脚本..."
    
    # 验证脚本文件存在
    if [ ! -f "$SCRIPT_DIR/preinstall.sh" ]; then
        error "找不到 preinstall.sh: $SCRIPT_DIR/preinstall.sh"
    fi
    
    if [ ! -f "$SCRIPT_DIR/postinstall.sh" ]; then
        error "找不到 postinstall.sh: $SCRIPT_DIR/postinstall.sh"
    fi
    
    # 创建脚本目录（pkgbuild 要求脚本目录只包含脚本文件）
    SCRIPTS_TEMP_DIR="$PKG_DIR/Scripts"
    mkdir -p "$SCRIPTS_TEMP_DIR" || error "无法创建脚本目录"
    
    # 复制安装脚本到脚本目录（pkgbuild 要求脚本名为 preinstall 和 postinstall，不带 .sh 扩展名）
    log "复制安装脚本到脚本目录..."
    cp "$SCRIPT_DIR/preinstall.sh" "$SCRIPTS_TEMP_DIR/preinstall" || error "复制 preinstall.sh 失败"
    cp "$SCRIPT_DIR/postinstall.sh" "$SCRIPTS_TEMP_DIR/postinstall" || error "复制 postinstall.sh 失败"
    
    # 验证脚本可执行性
    if [ ! -x "$SCRIPT_DIR/preinstall.sh" ]; then
        warn "preinstall.sh 不可执行，设置权限..."
        chmod +x "$SCRIPT_DIR/preinstall.sh"
    fi
    
    if [ ! -x "$SCRIPT_DIR/postinstall.sh" ]; then
        warn "postinstall.sh 不可执行，设置权限..."
        chmod +x "$SCRIPT_DIR/postinstall.sh"
    fi
    
    # 设置脚本权限（确保可执行）
    chmod +x "$SCRIPTS_TEMP_DIR/preinstall" || error "无法设置 preinstall 权限"
    chmod +x "$SCRIPTS_TEMP_DIR/postinstall" || error "无法设置 postinstall 权限"
    
    # 验证脚本文件存在
    if [ ! -f "$SCRIPTS_TEMP_DIR/preinstall" ] || [ ! -f "$SCRIPTS_TEMP_DIR/postinstall" ]; then
        error "脚本文件复制失败"
    fi
    
    log "脚本目录: $SCRIPTS_TEMP_DIR"
    log "  - preinstall: $(ls -lh "$SCRIPTS_TEMP_DIR/preinstall" 2>/dev/null | awk '{print $5, $9}')"
    log "  - postinstall: $(ls -lh "$SCRIPTS_TEMP_DIR/postinstall" 2>/dev/null | awk '{print $5, $9}')"
    
    # 复制权限脚本（从 scripts 目录，可选）
    SCRIPTS_SOURCE_DIR="$PROJECT_ROOT/scripts"
    if [ -d "$SCRIPTS_SOURCE_DIR" ]; then
        log "复制权限脚本..."
        PERMISSION_SCRIPTS=(
            "simple_permissions.sh"
            "force_permissions.sh"
            "trigger_permissions.sh"
            "add_to_permissions.sh"
            "request_permissions.sh"
        )
        
        for script in "${PERMISSION_SCRIPTS[@]}"; do
            if [ -f "$SCRIPTS_SOURCE_DIR/$script" ]; then
                cp "$SCRIPTS_SOURCE_DIR/$script" "$PKG_DIR/" 2>/dev/null && \
                    chmod +x "$PKG_DIR/$script" 2>/dev/null && \
                    log "  ✓ 已复制: $script" || warn "  ✗ 复制失败: $script"
            fi
        done
    else
        warn "找不到 scripts 目录: $SCRIPTS_SOURCE_DIR（权限脚本为可选）"
    fi
    
    # 验证关键脚本
    if [ ! -x "$SCRIPTS_TEMP_DIR/preinstall" ] || [ ! -x "$SCRIPTS_TEMP_DIR/postinstall" ]; then
        error "安装脚本权限设置失败"
    fi
    
    log "✓ 安装脚本准备完成"
}

# 创建组件包
create_component_package() {
    log "创建组件包..."
    
    # 验证应用目录结构
    if [ ! -d "$APP_DIR/RightFlow.app" ]; then
        error "找不到应用: $APP_DIR/RightFlow.app"
    fi
    
    log "应用目录: $APP_DIR"
    log "安装位置: /Applications"
    
    # 构建 pkgbuild 命令
    # 安装到系统目录 /Applications，需要管理员权限
    # 注意：--root 指向包含应用的目录，--install-location 指定安装位置
    # --scripts 指向包含 preinstall 和 postinstall 脚本的目录（脚本名不带 .sh 扩展名）
    SCRIPTS_TEMP_DIR="$PKG_DIR/Scripts"
    if [ ! -d "$SCRIPTS_TEMP_DIR" ]; then
        error "脚本目录不存在: $SCRIPTS_TEMP_DIR"
    fi
    PKGBUILD_CMD="pkgbuild --root \"$APP_DIR\" --scripts \"$SCRIPTS_TEMP_DIR\" --identifier \"$BUNDLE_ID\" --version \"$VERSION\" --install-location \"/Applications\""
    
    # 如果启用签名，添加签名参数
    if [ "$SIGN_PACKAGE" = true ] && [ -n "$SIGNING_IDENTITY" ]; then
        PKGBUILD_CMD="$PKGBUILD_CMD --sign \"$SIGNING_IDENTITY\""
        log "使用证书签名组件包: $SIGNING_IDENTITY"
    else
        log "创建未签名的组件包"
    fi
    
    # 执行命令
    log "执行 pkgbuild 命令..."
    eval "$PKGBUILD_CMD \"$PKG_DIR/RightFlow.pkg\"" || error "组件包创建失败"
    
    # 验证组件包内容和安装位置
    log "验证组件包内容..."
    if pkgutil --payload-files "$PKG_DIR/RightFlow.pkg" 2>/dev/null | grep -q "RightFlow.app"; then
        log "✓ 组件包包含应用文件"
        # 显示安装路径
        INSTALL_PATH=$(pkgutil --payload-files "$PKG_DIR/RightFlow.pkg" 2>/dev/null | grep "RightFlow.app" | head -1)
        log "  安装路径: $INSTALL_PATH"
        
        # 验证安装路径是否正确（应该是 /Applications/RightFlow.app）
        if echo "$INSTALL_PATH" | grep -q "^\./RightFlow\.app"; then
            log "✓ 安装路径正确（将安装到 /Applications/RightFlow.app）"
        else
            warn "⚠ 安装路径可能不正确: $INSTALL_PATH"
        fi
    else
        warn "⚠ 组件包可能不包含应用文件"
    fi
    
    log "组件包创建完成: $PKG_DIR/RightFlow.pkg"
}

# 创建分发包
create_distribution_package() {
    log "创建分发包..."
    
    # 确定安装域（强制使用系统域安装到 /Applications）
    # 系统域安装：enable_localSystem="true" - 安装到 /Applications（需要管理员权限）
    # 用户域安装：enable_currentUserHome="false" - 禁用用户域安装
    # anywhere 安装：enable_anywhere="false" - 禁用任意位置安装
    # 这样安装器只会显示"为所有用户安装"选项，隐藏其他选项
    INSTALL_DOMAIN="enable_localSystem=\"true\" enable_currentUserHome=\"false\" enable_anywhere=\"false\""
    log "使用系统域安装模式（强制安装到 /Applications）"
    log "  仅显示'为所有用户安装'选项"
    log "  禁用用户域安装（~/Applications）"
    log "  禁用任意位置安装"
    
    # 注意：强制使用系统域安装，确保应用只安装到 /Applications 目录
    
    # 注意：不再在构建时确定安装类型
    # 安装类型将在实际安装时通过 JavaScript 动态检测
    # 这样可以确保显示正确的信息（新安装或升级）
    
    # 创建分发 XML（如果不存在或需要更新）
    if [ ! -f "$PKG_DIR/Distribution.xml" ] || [ "$(grep -c "version=\"$VERSION\"" "$PKG_DIR/Distribution.xml" 2>/dev/null)" -eq 0 ]; then
        log "生成 Distribution.xml（安装类型: $INSTALL_TYPE）..."
        
        cat > "$PKG_DIR/Distribution.xml" << 'DIST_EOF'
<?xml version="1.0" encoding="utf-8"?>
<installer-gui-script minSpecVersion="1">
    <title>RightFlow DIST_VERSION</title>
    <organization>com.MacGo</organization>
    <domains DIST_INSTALL_DOMAIN/>
    <options customize="never" require-scripts="false" rootVolumeOnly="true" hostArchitectures="x86_64,arm64"/>
    <choices-outline>
        <line choice="default">
            <line choice="DIST_BUNDLE_ID"/>
        </line>
    </choices-outline>
    <choice id="default"/>
    <choice id="DIST_BUNDLE_ID" visible="false">
        <pkg-ref id="DIST_BUNDLE_ID"/>
    </choice>
    <pkg-ref id="DIST_BUNDLE_ID" version="DIST_VERSION" onConclusion="none">RightFlow.pkg</pkg-ref>
</installer-gui-script>
DIST_EOF
        # 替换占位符
        sed -i '' "s|DIST_VERSION|$VERSION|g" "$PKG_DIR/Distribution.xml"
        sed -i '' "s|DIST_BUILD_NUMBER|$BUILD_NUMBER|g" "$PKG_DIR/Distribution.xml"
        sed -i '' "s|DIST_BUNDLE_ID|$BUNDLE_ID|g" "$PKG_DIR/Distribution.xml"
        sed -i '' "s|DIST_INSTALL_DOMAIN|$INSTALL_DOMAIN|g" "$PKG_DIR/Distribution.xml"
        log "✓ Distribution.xml 已生成"
        
        # 使用 macOS 安装器的默认欢迎页面（不创建自定义欢迎页面）
        log "使用 macOS 安装器默认欢迎页面"
    else
        log "使用现有的 Distribution.xml"
    fi
    
    # 验证 Distribution.xml 存在
    if [ ! -f "$PKG_DIR/Distribution.xml" ]; then
        error "找不到 Distribution.xml: $PKG_DIR/Distribution.xml"
    fi
    
    # 验证组件包存在
    if [ ! -f "$PKG_DIR/RightFlow.pkg" ]; then
        error "找不到组件包: $PKG_DIR/RightFlow.pkg"
    fi
    
    # 构建 productbuild 命令
    PRODUCTBUILD_CMD="productbuild --distribution \"$PKG_DIR/Distribution.xml\" --package-path \"$PKG_DIR\""
    
    # 添加资源目录（包含欢迎页面）
    if [ -d "$PKG_DIR/Resources" ]; then
        PRODUCTBUILD_CMD="$PRODUCTBUILD_CMD --resources \"$PKG_DIR/Resources\""
        log "使用资源目录: $PKG_DIR/Resources"
    elif [ -d "$PROJECT_ROOT/Resources" ] || [ -d "$SCRIPT_DIR/Resources" ]; then
        RESOURCES_DIR="$PROJECT_ROOT"
        if [ -d "$SCRIPT_DIR/Resources" ]; then
            RESOURCES_DIR="$SCRIPT_DIR"
        fi
        PRODUCTBUILD_CMD="$PRODUCTBUILD_CMD --resources \"$RESOURCES_DIR\""
        log "使用资源目录: $RESOURCES_DIR"
    fi
    
    # 如果启用签名，添加签名参数
    if [ "$SIGN_PACKAGE" = true ] && [ -n "$SIGNING_IDENTITY" ]; then
        PRODUCTBUILD_CMD="$PRODUCTBUILD_CMD --sign \"$SIGNING_IDENTITY\""
        log "使用证书签名分发包: $SIGNING_IDENTITY"
    else
        log "创建未签名的分发包"
    fi
    
    # 执行命令
    log "执行 productbuild..."
    eval "$PRODUCTBUILD_CMD \"$DIST_DIR/RightFlow-$VERSION.pkg\"" || error "分发包创建失败"
    
    # 验证输出文件
    if [ ! -f "$DIST_DIR/RightFlow-$VERSION.pkg" ]; then
        error "分发包创建失败，输出文件不存在"
    fi
    
    log "✓ 分发包创建完成: $DIST_DIR/RightFlow-$VERSION.pkg"
}

# 验证包
verify_package() {
    log "验证安装包..."
    
    PKG_FILE="$DIST_DIR/RightFlow-$VERSION.pkg"
    
    if [ ! -f "$PKG_FILE" ]; then
        error "找不到生成的安装包: $PKG_FILE"
    fi
    
    # 检查包大小
    PKG_SIZE=$(du -h "$PKG_FILE" | cut -f1)
    PKG_SIZE_BYTES=$(stat -f%z "$PKG_FILE" 2>/dev/null || stat -c%s "$PKG_FILE" 2>/dev/null || echo "unknown")
    log "安装包大小: $PKG_SIZE ($PKG_SIZE_BYTES 字节)"
    
    # 检查最小大小（至少应该有几MB）
    MIN_SIZE=$((5 * 1024 * 1024))  # 5MB
    if [ "$PKG_SIZE_BYTES" != "unknown" ] && [ "$PKG_SIZE_BYTES" -lt "$MIN_SIZE" ]; then
        warn "安装包大小异常小，可能存在问题"
    fi
    
    # 验证包结构
    log "验证包结构..."
    if pkgutil --check-signature "$PKG_FILE" >/dev/null 2>&1 || [ "$SIGN_PACKAGE" = false ]; then
        log "✓ 包结构验证通过"
    else
        warn "包结构验证失败"
    fi
    
    # 验证包签名
    if [ "$SIGN_PACKAGE" = true ] && [ -n "$SIGNING_IDENTITY" ]; then
        log "验证包签名..."
        SIGNATURE_INFO=$(pkgutil --check-signature "$PKG_FILE" 2>&1)
        if echo "$SIGNATURE_INFO" | grep -q "Status: signed"; then
            log "✅ 包签名验证成功"
            # 提取签名者信息
            SIGNER=$(echo "$SIGNATURE_INFO" | grep "Authority:" | head -1 | sed 's/.*Authority: //' || echo "unknown")
            log "  签名者: $SIGNER"
        else
            warn "❌ 包签名验证失败"
            echo "$SIGNATURE_INFO" | head -5
        fi
    else
        log "ℹ️  包未签名（这是正常的，如果未启用签名）"
    fi
    
    # 验证包内容（检查是否包含应用）
    log "验证包内容..."
    if pkgutil --payload-files "$PKG_FILE" 2>/dev/null | grep -q "RightFlow.app"; then
        log "✓ 包内容验证通过（包含应用文件）"
    else
        warn "包内容验证失败（未找到应用文件）"
    fi
    
    log "安装包验证完成"
}

# 公证安装包
notarize_package() {
    if [ "$NOTARIZE_PACKAGE" = false ]; then
        log "跳过公证（已禁用）"
        return
    fi
    
    if [ -z "$APPLE_ID" ] || [ -z "$APP_PASSWORD" ]; then
        warn "公证配置不完整，跳过公证"
        warn "要启用公证，请设置 APPLE_ID 和 APP_PASSWORD"
        return
    fi
    
    log "开始公证安装包..."
    
    # 上传到公证服务
    log "上传安装包到 Apple 公证服务..."
    local upload_result=$(xcrun notarytool submit "$DIST_DIR/RightFlow-$VERSION.pkg" \
        --apple-id "$APPLE_ID" \
        --password "$APP_PASSWORD" \
        --team-id "$TEAM_ID" \
        --wait 2>&1)
    
    if echo "$upload_result" | grep -q "status: Accepted"; then
        log "✅ 公证成功"
        
        # 装订公证票据
        log "装订公证票据到安装包..."
        xcrun stapler staple "$DIST_DIR/RightFlow-$VERSION.pkg" || warn "装订公证票据失败"
        
        log "公证完成，安装包现在可以被 Gatekeeper 信任"
    else
        warn "❌ 公证失败"
        echo "$upload_result"
    fi
}

# 创建安装说明
create_readme() {
    log "创建安装说明..."
    
    cat > "$DIST_DIR/README.md" << EOF
# RightFlow $VERSION 安装说明

## 系统要求
- macOS 12.4 或更高版本
- 支持 Apple Silicon (M1/M2) 和 Intel 处理器

## 安装步骤

### 方法一：图形界面安装

1. 双击 \`RightFlow-$VERSION.pkg\` 开始安装
2. 按照安装向导完成安装
3. 安装完成后，启动 RightFlow 应用

### 方法二：命令行安装（推荐，可检测升级）

使用提供的安装脚本，可以在安装前自动检测是否是升级：

\`\`\`bash
./install_pkg.sh RightFlow-$VERSION.pkg
\`\`\`

**脚本功能：**
- ✅ 自动检测是否已安装旧版本
- ✅ 显示当前版本和升级版本
- ✅ 区分新安装和升级安装
- ✅ 安装前确认提示

**示例输出：**
- 升级安装：显示 "检测到升级安装" 和版本信息
- 新安装：显示 "检测到新安装"

或者直接使用 \`installer\` 命令：

\`\`\`bash
sudo installer -pkg RightFlow-$VERSION.pkg -target /
\`\`\`

### 权限设置

安装完成后，需要授予以下权限：
   - 辅助功能权限
   - 屏幕录制权限
   - 自动化权限

## 权限设置

### 辅助功能权限
1. 打开 系统偏好设置 > 安全性与隐私 > 隐私 > 辅助功能
2. 点击锁图标并输入密码
3. 勾选 RightFlow 应用

### 屏幕录制权限
1. 打开 系统偏好设置 > 安全性与隐私 > 隐私 > 屏幕录制
2. 点击锁图标并输入密码
3. 勾选 RightFlow 应用

### 自动化权限
1. 打开 系统偏好设置 > 安全性与隐私 > 隐私 > 自动化
2. 点击锁图标并输入密码
3. 勾选 RightFlow 应用

## 卸载

要卸载 RightFlow，请执行以下步骤：

1. 退出 RightFlow 应用
2. 删除 \`/Applications/RightFlow.app\`
3. 删除用户数据（可选）：
   - \`~/Library/Application Support/com.MacGo.RightClicks\`
   - \`~/Library/Preferences/com.MacGo.RightClicks.plist\`

## 技术支持

如有问题，请联系技术支持。

---
构建时间: $(date)
版本: $VERSION
构建号: $BUILD_NUMBER
EOF
    
    log "安装说明创建完成: $DIST_DIR/README.md"
}

# 主函数
main() {
    log "开始构建 RightFlow PKG 安装包..."
    log "项目路径: $PROJECT_ROOT"
    log "构建目录: $BUILD_DIR"
    log "分发目录: $DIST_DIR"
    
    # 首先读取版本信息
    read_version_info
    
    # 检测安装类型（新安装或升级）
    detect_install_type
    
    # 检测签名证书
    detect_signing_identity
    
    check_dependencies
    clean_build
    copy_external_app
    create_install_scripts
    create_component_package
    create_distribution_package
    verify_package
    notarize_package
    create_readme
    
    log "构建完成！"
    log "安装包位置: $DIST_DIR/RightFlow-$VERSION.pkg"
    log "安装说明: $DIST_DIR/README.md"
    
    # 显示包信息
    echo ""
    echo -e "${BLUE}=== 构建结果 ===${NC}"
    echo -e "安装包: ${GREEN}$DIST_DIR/RightFlow-$VERSION.pkg${NC}"
    echo -e "大小: ${GREEN}$(du -h "$DIST_DIR/RightFlow-$VERSION.pkg" | cut -f1)${NC}"
    echo -e "说明文档: ${GREEN}$DIST_DIR/README.md${NC}"
    echo ""
}

# 执行主函数
main "$@"
