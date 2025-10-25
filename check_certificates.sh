#!/bin/bash

# 检查可用的签名证书脚本
# 用于帮助用户了解当前系统中的证书情况

echo "🔍 检查系统中的签名证书..."
echo ""

# 检查所有可用的证书
echo "📋 所有可用的证书:"
security find-identity -v -p codesigning
echo ""

# 检查 Developer ID Installer 证书
echo "🔐 Developer ID Installer 证书:"
INSTALLER_CERTS=$(security find-identity -v -p codesigning | grep "Developer ID Installer")
if [ -n "$INSTALLER_CERTS" ]; then
    echo "$INSTALLER_CERTS"
    echo ""
    echo "✅ 找到 Developer ID Installer 证书，可以签名 PKG 安装包"
else
    echo "❌ 未找到 Developer ID Installer 证书"
    echo ""
    echo "📝 要获取 Developer ID Installer 证书，请："
    echo "1. 访问 Apple Developer 网站 (https://developer.apple.com)"
    echo "2. 登录你的开发者账户"
    echo "3. 进入 Certificates, Identifiers & Profiles"
    echo "4. 创建新的 Developer ID Installer 证书"
    echo "5. 下载并安装证书到钥匙串"
    echo ""
    echo "💡 或者，你可以使用未签名的安装包（设置 SIGN_PACKAGE=false）"
fi

echo ""
echo "🔧 当前构建脚本配置:"
echo "SIGN_PACKAGE=true  # 启用签名"
echo "SIGNING_IDENTITY=\"\"  # 自动检测证书"
echo ""
echo "📖 要手动指定证书，请修改 buildPKG/build_pkg.sh 中的 SIGNING_IDENTITY"
