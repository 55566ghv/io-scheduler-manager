#!/system/bin/sh
# =============================================================================
# I/O Scheduler Manager - Background Service
# 后台服务：在系统启动后应用 I/O 调度器设置
# =============================================================================

SCRIPT_DIR=${0%/*}
MODDIR="${MODDIR:-$SCRIPT_DIR/..}"

# 加载公共库
if [ -f "$MODDIR/lib/common.sh" ]; then
    . "$MODDIR/lib/common.sh"
else
    log -p e -t io-scheduler "无法加载公共库：$MODDIR/lib/common.sh"
    exit 1
fi

# 配置文件路径
CONFIG_FILE="$MODDIR/config/io-scheduler.conf"

# 主程序
main() {
    # 等待系统初始化完成（存储设备挂载）
    log -p i -t io-scheduler "[service] 等待系统初始化..."
    sleep 30
    
    # 获取配置的调度器
    local scheduler
    scheduler=$(get_configured_scheduler "$CONFIG_FILE" "kyber")
    
    # 应用调度器设置
    set_scheduler "$scheduler"
    
    log -p i -t io-scheduler "[service] I/O 调度器服务启动完成，使用调度器：$scheduler"
}

# 执行主程序
main
