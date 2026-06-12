#!/system/bin/sh
# =============================================================================
# I/O Scheduler Manager - Service Script
# 启动后台服务
# =============================================================================

SCRIPT_DIR=${0%/*}
MODDIR="${MODDIR:-$SCRIPT_DIR}"

# 加载公共库
if [ -f "$MODDIR/lib/common.sh" ]; then
    . "$MODDIR/lib/common.sh"
else
    log -p e -t io-scheduler "无法加载公共库：$MODDIR/lib/common.sh"
    exit 1
fi

# 主程序
main() {
    log -p i -t io-scheduler "[service] I/O 调度器管理器服务启动"
    
    # 设置权限
    set_permissions "$MODDIR"
    
    # 启动 I/O 调度器服务（后台运行）
    "$MODDIR/service.d/io-scheduler-service.sh" &
    
    log -p i -t io-scheduler "[service] I/O 调度器管理器服务启动完成"
}

# 执行主程序
main
