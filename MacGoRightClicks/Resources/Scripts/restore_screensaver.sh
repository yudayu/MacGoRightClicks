#!/bin/bash
# 恢复系统屏保设置

echo "🌙 正在恢复系统屏保设置..."

# 查找并终止 caffeinate 进程
PID=$(pgrep caffeinate)

if [ -n "$PID" ]; then
    kill $PID
    echo "✅ 已终止 caffeinate 进程 (PID: $PID)，屏保功能已恢复。"
else
    echo "ℹ️ 未发现 caffeinate 进程，系统屏保已处于正常状态。"
fi
