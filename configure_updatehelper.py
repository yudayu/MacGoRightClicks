#!/usr/bin/env python3
"""
自动配置 UpdateHelper target 的脚本
这个脚本会修改 project.pbxproj 文件，添加 UpdateHelper target 和相关配置
"""

import re
import uuid
import sys

def gen_uuid():
    """生成 24 位十六进制 UUID"""
    return ''.join(format(int(x, 16), '024X')[:6] for x in str(uuid.uuid4()).replace('-', '').split())[:24]

def main():
    project_file = 'MacGoRightClicks.xcodeproj/project.pbxproj'
    
    print("正在读取 project.pbxproj...")
    with open(project_file, 'r') as f:
        content = f.read()
    
    # 检查是否已存在 UpdateHelper target
    if re.search(r'PBXNativeTarget.*UpdateHelper', content):
        print("UpdateHelper target 已存在，跳过配置")
        return
    
    print("开始配置 UpdateHelper target...")
    
    # 生成新的 UUID
    target_uuid = gen_uuid()
    sources_uuid = gen_uuid()
    frameworks_uuid = gen_uuid()
    resources_uuid = gen_uuid()
    config_list_uuid = gen_uuid()
    config_debug_uuid = gen_uuid()
    config_release_uuid = gen_uuid()
    dependency_uuid = gen_uuid()
    proxy_uuid = gen_uuid()
    
    print(f"生成的 UUID: target={target_uuid}, sources={sources_uuid}")
    
    # 1. 在 PBXNativeTarget section 添加 UpdateHelper target
    target_section = f"""
		69117A{target_uuid[:6]}2EA3C00400405D40 /* UpdateHelper */ = {{
			isa = PBXNativeTarget;
			buildConfigurationList = 69117A{config_list_uuid[:6]}2EA3C00500405D40 /* Build configuration list for PBXNativeTarget "UpdateHelper" */;
			buildPhases = (
				69117A{sources_uuid[:6]}2EA3C00600405D40 /* Sources */,
				69117A{frameworks_uuid[:6]}2EA3C00700405D40 /* Frameworks */,
				69117A{resources_uuid[:6]}2EA3C00800405D40 /* Resources */,
			);
			buildRules = (
			);
			dependencies = (
			);
			name = UpdateHelper;
			productName = UpdateHelper;
			productReference = 69117A812EA3C00100405D40 /* UpdateHelper */;
			productType = "com.apple.product-type.tool";
		}};"""
    
    # 在 FinderSyncExt target 之后插入
    content = re.sub(
        r'(6950E43C2D98168700CE8758 /\* FinderSyncExt \*/ = \{.*?productType = "com.apple.product-type.app-extension";\s*\};\s*)',
        r'\1' + target_section,
        content,
        flags=re.DOTALL
    )
    
    # 2. 在 PBXSourcesBuildPhase section 添加 Sources phase
    sources_phase = f"""
		69117A{sources_uuid[:6]}2EA3C00600405D40 /* Sources */ = {{
			isa = PBXSourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
				69117A822EA3C00200405D40 /* UpdateHelper.swift in Sources */,
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};"""
    
    content = re.sub(
        r'(698B77862D5F24A200298FA7 /\* Sources \*/ = \{.*?runOnlyForDeploymentPostprocessing = 0;\s*\};\s*/\* End PBXSourcesBuildPhase section \*/)',
        r'\1' + sources_phase,
        content,
        flags=re.DOTALL
    )
    
    # 3. 在 PBXFrameworksBuildPhase section 添加 Frameworks phase
    frameworks_phase = f"""
		69117A{frameworks_uuid[:6]}2EA3C00700405D40 /* Frameworks */ = {{
			isa = PBXFrameworksBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};"""
    
    content = re.sub(
        r'(698B77872D5F24A200298FA7 /\* Frameworks \*/ = \{.*?runOnlyForDeploymentPostprocessing = 0;\s*\};\s*/\* End PBXFrameworksBuildPhase section \*/)',
        r'\1' + frameworks_phase,
        content,
        flags=re.DOTALL
    )
    
    # 4. 在 PBXResourcesBuildPhase section 添加 Resources phase
    resources_phase = f"""
		69117A{resources_uuid[:6]}2EA3C00800405D40 /* Resources */ = {{
			isa = PBXResourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};"""
    
    content = re.sub(
        r'(698B77882D5F24A200298FA7 /\* Resources \*/ = \{.*?runOnlyForDeploymentPostprocessing = 0;\s*\};\s*/\* End PBXResourcesBuildPhase section \*/)',
        r'\1' + resources_phase,
        content,
        flags=re.DOTALL
    )
    
    # 5. 在 targets 列表中添加 UpdateHelper
    content = re.sub(
        r'(targets = \(\s*698B77892D5F24A200298FA7 /\* RightFlow \*/,.*?6950E43C2D98168700CE8758 /\* FinderSyncExt \*/,)',
        r'\1\n\t\t\t69117A' + target_uuid[:6] + '2EA3C00400405D40 /* UpdateHelper */,',
        content
    )
    
    # 6. 添加 Build Configuration List
    config_list = f"""
		69117A{config_list_uuid[:6]}2EA3C00500405D40 /* Build configuration list for PBXNativeTarget "UpdateHelper" */ = {{
			isa = XCConfigurationList;
			buildConfigurations = (
				69117A{config_debug_uuid[:6]}2EA3C00900405D40 /* StandaloneDebug */,
				69117A{config_release_uuid[:6]}2EA3C00A00405D40 /* StandaloneRelease */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = StandaloneRelease;
		}};"""
    
    # 在 FinderSyncExt 的 config list 之后添加
    content = re.sub(
        r'(6950E4462D98168700CE8758 /\* Build configuration list for PBXNativeTarget "FinderSyncExt" \*/ = \{.*?defaultConfigurationName = StandaloneRelease;\s*\};\s*)',
        r'\1' + config_list,
        content,
        flags=re.DOTALL
    )
    
    # 7. 添加 Build Configuration
    config_debug = f"""
		69117A{config_debug_uuid[:6]}2EA3C00900405D40 /* StandaloneDebug */ = {{
			isa = XCBuildConfiguration;
			baseConfigurationReference = 69820EC92D7D8FD5006E9ED9 /* Standalone.xcconfig */;
			buildSettings = {{
				ALWAYS_SEARCH_USER_PATHS = NO;
				ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES;
				CLANG_ANALYZER_NONNULL = YES;
				CLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;
				CLANG_CXX_LANGUAGE_STANDARD = "gnu++20";
				CLANG_ENABLE_MODULES = YES;
				CLANG_ENABLE_OBJC_ARC = YES;
				CLANG_ENABLE_OBJC_WEAK = YES;
				CLANG_WARN_BLOCK_CAPTURE_AUTORELEASING = YES;
				CLANG_WARN_BOOL_CONVERSION = YES;
				CLANG_WARN_COMMA = YES;
				CLANG_WARN_CONSTANT_CONVERSION = YES;
				CLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS = YES;
				CLANG_WARN_DIRECT_OBJC_ISA_USAGE = YES_ERROR;
				CLANG_WARN_DOCUMENTATION_COMMENTS = YES;
				CLANG_WARN_EMPTY_BODY = YES;
				CLANG_WARN_ENUM_CONVERSION = YES;
				CLANG_WARN_INFINITE_RECURSION = YES;
				CLANG_WARN_INT_CONVERSION = YES;
				CLANG_WARN_NON_LITERAL_NULL_CONVERSION = YES;
				CLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF = YES;
				CLANG_WARN_OBJC_LITERAL_CONVERSION = YES;
				CLANG_WARN_OBJC_ROOT_CLASS = YES_ERROR;
				CLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER = YES;
				CLANG_WARN_RANGE_LOOP_ANALYSIS = YES;
				CLANG_WARN_STRICT_PROTOTYPES = YES;
				CLANG_WARN_SUSPICIOUS_MOVE = YES;
				CLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;
				CLANG_WARN_UNREACHABLE_CODE = YES;
				CLANG_WARN__DUPLICATE_METHOD_MATCH = YES;
				CODE_SIGN_IDENTITY = "Apple Development";
				CODE_SIGN_STYLE = Automatic;
				COPY_PHASE_STRIP = NO;
				CURRENT_PROJECT_VERSION = 20251230;
				DEBUG_INFORMATION_FORMAT = dwarf;
				DEVELOPMENT_TEAM = 32PM2B225A;
				ENABLE_HARDENED_RUNTIME = YES;
				ENABLE_STRICT_OBJC_MSGSEND = YES;
				ENABLE_TESTABILITY = YES;
				ENABLE_USER_SCRIPT_SANDBOXING = YES;
				GCC_C_LANGUAGE_STANDARD = gnu17;
				GCC_DYNAMIC_NO_PIC = NO;
				GCC_NO_COMMON_BLOCKS = YES;
				GCC_OPTIMIZATION_LEVEL = 0;
				GCC_PREPROCESSOR_DEFINITIONS = (
					"STANDALONE=1",
					"$(inherited)",
				);
				GCC_WARN_64_TO_32_BIT_CONVERSION = YES;
				GCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;
				GCC_WARN_UNDECLARED_SELECTOR = YES;
				GCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;
				GCC_WARN_UNUSED_FUNCTION = YES;
				GCC_WARN_UNUSED_VARIABLE = YES;
				GENERATE_INFOPLIST_FILE = YES;
				LD_RUNPATH_SEARCH_PATHS = (
					"$(inherited)",
					"@executable_path/../Frameworks",
				);
				LOCALIZATION_PREFERS_STRING_CATALOGS = YES;
				MACOSX_DEPLOYMENT_TARGET = 13.5;
				MARKETING_VERSION = 2.1.9;
				MTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;
				MTL_FAST_MATH = YES;
				ONLY_ACTIVE_ARCH = NO;
				PRODUCT_BUNDLE_IDENTIFIER = com.MacGo.RightClicks.UpdateHelper;
				PRODUCT_NAME = "$(TARGET_NAME)";
				SDKROOT = macosx;
				SWIFT_ACTIVE_COMPILATION_CONDITIONS = "STANDALONE $(inherited)";
				SWIFT_EMIT_LOC_STRINGS = YES;
				SWIFT_OPTIMIZATION_LEVEL = "-Onone";
				SWIFT_VERSION = 5.0;
			}};
			name = StandaloneDebug;
		}};"""
    
    config_release = f"""
		69117A{config_release_uuid[:6]}2EA3C00A00405D40 /* StandaloneRelease */ = {{
			isa = XCBuildConfiguration;
			baseConfigurationReference = 69820EC92D7D8FD5006E9ED9 /* Standalone.xcconfig */;
			buildSettings = {{
				ALWAYS_SEARCH_USER_PATHS = NO;
				ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES;
				CLANG_ANALYZER_NONNULL = YES;
				CLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;
				CLANG_CXX_LANGUAGE_STANDARD = "gnu++20";
				CLANG_ENABLE_MODULES = YES;
				CLANG_ENABLE_OBJC_ARC = YES;
				CLANG_ENABLE_OBJC_WEAK = YES;
				CLANG_WARN_BLOCK_CAPTURE_AUTORELEASING = YES;
				CLANG_WARN_BOOL_CONVERSION = YES;
				CLANG_WARN_COMMA = YES;
				CLANG_WARN_CONSTANT_CONVERSION = YES;
				CLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS = YES;
				CLANG_WARN_DIRECT_OBJC_ISA_USAGE = YES_ERROR;
				CLANG_WARN_DOCUMENTATION_COMMENTS = YES;
				CLANG_WARN_EMPTY_BODY = YES;
				CLANG_WARN_ENUM_CONVERSION = YES;
				CLANG_WARN_INFINITE_RECURSION = YES;
				CLANG_WARN_INT_CONVERSION = YES;
				CLANG_WARN_NON_LITERAL_NULL_CONVERSION = YES;
				CLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF = YES;
				CLANG_WARN_OBJC_LITERAL_CONVERSION = YES;
				CLANG_WARN_OBJC_ROOT_CLASS = YES_ERROR;
				CLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER = YES;
				CLANG_WARN_RANGE_LOOP_ANALYSIS = YES;
				CLANG_WARN_STRICT_PROTOTYPES = YES;
				CLANG_WARN_SUSPICIOUS_MOVE = YES;
				CLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;
				CLANG_WARN_UNREACHABLE_CODE = YES;
				CLANG_WARN__DUPLICATE_METHOD_MATCH = YES;
				CODE_SIGN_IDENTITY = "Apple Development";
				CODE_SIGN_STYLE = Automatic;
				COPY_PHASE_STRIP = NO;
				CURRENT_PROJECT_VERSION = 20251230;
				DEBUG_INFORMATION_FORMAT = dwarf;
				DEVELOPMENT_TEAM = 32PM2B225A;
				ENABLE_HARDENED_RUNTIME = YES;
				ENABLE_STRICT_OBJC_MSGSEND = YES;
				ENABLE_TESTABILITY = YES;
				ENABLE_USER_SCRIPT_SANDBOXING = YES;
				GCC_C_LANGUAGE_STANDARD = gnu17;
				GCC_DYNAMIC_NO_PIC = NO;
				GCC_NO_COMMON_BLOCKS = YES;
				GCC_OPTIMIZATION_LEVEL = 0;
				GCC_PREPROCESSOR_DEFINITIONS = (
					"STANDALONE=1",
					"$(inherited)",
				);
				GCC_WARN_64_TO_32_BIT_CONVERSION = YES;
				GCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;
				GCC_WARN_UNDECLARED_SELECTOR = YES;
				GCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;
				GCC_WARN_UNUSED_FUNCTION = YES;
				GCC_WARN_UNUSED_VARIABLE = YES;
				GENERATE_INFOPLIST_FILE = YES;
				LD_RUNPATH_SEARCH_PATHS = (
					"$(inherited)",
					"@executable_path/../Frameworks",
				);
				LOCALIZATION_PREFERS_STRING_CATALOGS = YES;
				MACOSX_DEPLOYMENT_TARGET = 13.5;
				MARKETING_VERSION = 2.1.9;
				MTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;
				MTL_FAST_MATH = YES;
				ONLY_ACTIVE_ARCH = NO;
				PRODUCT_BUNDLE_IDENTIFIER = com.MacGo.RightClicks.UpdateHelper;
				PRODUCT_NAME = "$(TARGET_NAME)";
				SDKROOT = macosx;
				SWIFT_ACTIVE_COMPILATION_CONDITIONS = "STANDALONE $(inherited)";
				SWIFT_EMIT_LOC_STRINGS = YES;
				SWIFT_OPTIMIZATION_LEVEL = 0;
				SWIFT_VERSION = 5.0;
			}};
			name = StandaloneRelease;
		}};"""
    
    # 在 FinderSyncExt 的配置之后添加
    # 需要找到合适的位置插入配置
    
    # 8. 添加依赖关系（在 RightFlow target 的 dependencies 中添加）
    dependency = f"""
		69117A{dependency_uuid[:6]}2EA3C00B00405D40 /* PBXTargetDependency */ = {{
			isa = PBXTargetDependency;
			target = 69117A{target_uuid[:6]}2EA3C00400405D40 /* UpdateHelper */;
			targetProxy = 69117A{proxy_uuid[:6]}2EA3C00C00405D40 /* PBXContainerItemProxy */;
		}};"""
    
    content = re.sub(
        r'(6950E4442D98168700CE8758 /\* PBXTargetDependency \*/ = \{.*?targetProxy = 6950E4432D98168700CE8758 /\* PBXContainerItemProxy \*/;\s*\};\s*/\* End PBXTargetDependency section \*/)',
        r'\1' + dependency,
        content,
        flags=re.DOTALL
    )
    
    # 9. 添加 ContainerItemProxy
    proxy = f"""
		69117A{proxy_uuid[:6]}2EA3C00C00405D40 /* PBXContainerItemProxy */ = {{
			isa = PBXContainerItemProxy;
			containerPortal = 698B77822D5F24A200298FA7 /* Project object */;
			proxyType = 1;
			remoteGlobalIDString = 69117A{target_uuid[:6]}2EA3C00400405D40;
			remoteInfo = UpdateHelper;
		}};"""
    
    content = re.sub(
        r'(6950E4432D98168700CE8758 /\* PBXContainerItemProxy \*/ = \{.*?remoteInfo = FinderExt;\s*\};\s*/\* End PBXContainerItemProxy section \*/)',
        r'\1' + proxy,
        content,
        flags=re.DOTALL
    )
    
    # 10. 在 RightFlow target 的 dependencies 中添加 UpdateHelper
    content = re.sub(
        r'(dependencies = \(\s*6950E4442D98168700CE8758 /\* PBXTargetDependency \*/,)',
        r'\1\n\t\t\t\t69117A' + dependency_uuid[:6] + '2EA3C00B00405D40 /* PBXTargetDependency */,',
        content
    )
    
    # 11. 在 RightFlow target 的 buildPhases 中添加 Copy Files phase（如果还没有）
    # 检查是否已有 Copy UpdateHelper phase
    if 'Copy UpdateHelper' not in content:
        # 需要在 buildPhases 中添加
        content = re.sub(
            r'(698B77DD2D618EA200298FA7 /\* Embed Foundation Extensions \*/,)',
            r'\1\n\t\t\t\t69117A842EA3C00400405D40 /* Copy UpdateHelper */,',
            content
        )
    
    print("配置完成，正在保存...")
    
    # 备份原文件
    import shutil
    shutil.copy(project_file, project_file + '.backup')
    print(f"已备份原文件到 {project_file}.backup")
    
    # 写入新内容
    with open(project_file, 'w') as f:
        f.write(content)
    
    print("✅ UpdateHelper target 配置完成！")
    print("\n接下来需要在 Xcode 中：")
    print("1. 打开项目，确认 UpdateHelper target 已创建")
    print("2. 在 RightFlow target 的 Build Phases > Copy Files 中添加 UpdateHelper")
    print("3. 设置 Destination: Wrapper, Subpath: Contents/Helpers")
    print("4. 重新构建项目")

if __name__ == '__main__':
    main()




