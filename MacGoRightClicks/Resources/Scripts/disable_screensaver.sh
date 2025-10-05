#!/bin/bash
# 禁止系统启动屏保
# 保持显示器常亮

echo "🔋 正在禁止系统启动屏保..."

# 启动 caffeinate，防止显示器进入睡眠
nohup caffeinate -dims > /dev/null 2>&1 &
PID=$!

echo "✅ 屏保已禁用。当前 caffeinate 进程 PID: $PID"
echo "ℹ️ 运行以下命令可恢复屏保："
echo "   kill $PID"
