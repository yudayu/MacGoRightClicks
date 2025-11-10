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
    
    # 复制安装脚本（从 buildPKG 目录）
    cp "$SCRIPT_DIR/preinstall.sh" "$PKG_DIR/"
    cp "$SCRIPT_DIR/postinstall.sh" "$PKG_DIR/"
    
    # 复制权限脚本（从 scripts 目录）
    SCRIPTS_DIR="$PROJECT_ROOT/scripts"
    if [ -d "$SCRIPTS_DIR" ]; then
        cp "$SCRIPTS_DIR/simple_permissions.sh" "$PKG_DIR/" 2>/dev/null || true
        cp "$SCRIPTS_DIR/force_permissions.sh" "$PKG_DIR/" 2>/dev/null || true
        cp "$SCRIPTS_DIR/trigger_permissions.sh" "$PKG_DIR/" 2>/dev/null || true
        cp "$SCRIPTS_DIR/add_to_permissions.sh" "$PKG_DIR/" 2>/dev/null || true
        cp "$SCRIPTS_DIR/request_permissions.sh" "$PKG_DIR/" 2>/dev/null || true
    else
        warn "找不到 scripts 目录: $SCRIPTS_DIR"
    fi
    
    # 设置脚本权限
    chmod +x "$PKG_DIR/preinstall.sh"
    chmod +x "$PKG_DIR/postinstall.sh"
    chmod +x "$PKG_DIR/simple_permissions.sh" 2>/dev/null || true
    chmod +x "$PKG_DIR/force_permissions.sh" 2>/dev/null || true
    chmod +x "$PKG_DIR/trigger_permissions.sh" 2>/dev/null || true
    chmod +x "$PKG_DIR/add_to_permissions.sh" 2>/dev/null || true
    chmod +x "$PKG_DIR/request_permissions.sh" 2>/dev/null || true
    
    log "安装脚本准备完成"
}

# 创建组件包
create_component_package() {
    log "创建组件包..."
    
    # 构建 pkgbuild 命令
    PKGBUILD_CMD="pkgbuild --root \"$APP_DIR\" --scripts \"$PKG_DIR\" --identifier \"$BUNDLE_ID\" --version \"$VERSION\" --install-location \"/Applications\""
    
    # 如果启用签名，添加签名参数
    if [ "$SIGN_PACKAGE" = true ] && [ -n "$SIGNING_IDENTITY" ]; then
        PKGBUILD_CMD="$PKGBUILD_CMD --sign \"$SIGNING_IDENTITY\""
        log "使用证书签名组件包: $SIGNING_IDENTITY"
    else
        log "创建未签名的组件包"
    fi
    
    # 执行命令
    eval "$PKGBUILD_CMD \"$PKG_DIR/RightFlow.pkg\"" || error "组件包创建失败"
    
    log "组件包创建完成: $PKG_DIR/RightFlow.pkg"
}

# 创建分发包
create_distribution_package() {
    log "创建分发包..."
    
    # 创建分发 XML
    cat > "$PKG_DIR/Distribution.xml" << EOF
<?xml version="1.0" encoding="utf-8"?>
<installer-gui-script minSpecVersion="1">
    <title>RightFlow $VERSION</title>
    <organization>com.MacGo</organization>
    <domains enable_localSystem="true"/>
    <options customize="never" require-scripts="true"/>
    <choices-outline>
        <line choice="default">
            <line choice="$BUNDLE_ID"/>
        </line>
    </choices-outline>
    <choice id="default"/>
    <choice id="$BUNDLE_ID" visible="false">
        <pkg-ref id="$BUNDLE_ID"/>
    </choice>
    <pkg-ref id="$BUNDLE_ID" version="$VERSION" onConclusion="none">RightFlow.pkg</pkg-ref>
</installer-gui-script>
EOF
    
    # 构建 productbuild 命令
    PRODUCTBUILD_CMD="productbuild --distribution \"$PKG_DIR/Distribution.xml\" --package-path \"$PKG_DIR\" --resources \"$PROJECT_ROOT\""
    
    # 如果启用签名，添加签名参数
    if [ "$SIGN_PACKAGE" = true ] && [ -n "$SIGNING_IDENTITY" ]; then
        PRODUCTBUILD_CMD="$PRODUCTBUILD_CMD --sign \"$SIGNING_IDENTITY\""
        log "使用证书签名分发包: $SIGNING_IDENTITY"
    else
        log "创建未签名的分发包"
    fi
    
    # 执行命令
    eval "$PRODUCTBUILD_CMD \"$DIST_DIR/RightFlow-$VERSION.pkg\"" || error "分发包创建失败"
    
    log "分发包创建完成: $DIST_DIR/RightFlow-$VERSION.pkg"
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
    log "安装包大小: $PKG_SIZE"
    
    # 验证包签名
    if [ "$SIGN_PACKAGE" = true ] && [ -n "$SIGNING_IDENTITY" ]; then
        log "验证包签名..."
        if pkgutil --check-signature "$PKG_FILE" >/dev/null 2>&1; then
            log "✅ 包签名验证成功"
        else
            warn "❌ 包签名验证失败"
        fi
    else
        log "ℹ️  包未签名（这是正常的，如果未启用签名）"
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

1. 双击 \`RightFlow-$VERSION.pkg\` 开始安装
2. 按照安装向导完成安装
3. 安装完成后，启动 RightFlow 应用
4. 授予以下权限：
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
