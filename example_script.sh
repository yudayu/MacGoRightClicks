#!/bin/bash

# 示例脚本：文件信息统计
# 这个脚本演示了如何接收和使用上下文参数

echo "=== 脚本执行信息 ==="
echo "脚本名称: 文件信息统计"
echo "执行时间: $(date)"
echo ""

echo "=== 目标目录信息 ==="
echo "目标路径: $TARGET_PATH"
echo "目录大小: $(du -sh "$TARGET_PATH" | cut -f1)"
echo "文件数量: $(find "$TARGET_PATH" -type f | wc -l)"
echo "目录数量: $(find "$TARGET_PATH" -type d | wc -l)"
echo ""

echo "=== 选中文件信息 ==="
echo "选中文件数量: $SELECTED_COUNT"
if [ "$SELECTED_COUNT" -gt 0 ]; then
    echo "选中的文件列表:"
    echo "$SELECTED_PATHS" | while read -r file; do
        if [ -f "$file" ]; then
            echo "  - $file ($(stat -f%z "$file") bytes)"
        elif [ -d "$file" ]; then
            echo "  - $file (目录)"
        fi
    done
else
    echo "没有选中任何文件"
fi
echo ""

echo "=== 目录内容预览 ==="
echo "前10个文件/目录:"
ls -la "$TARGET_PATH" | head -11
echo ""

echo "脚本执行完成！"
