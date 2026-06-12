#!/system/bin/sh
# =============================================================================
# I/O Scheduler Manager - Post-FS-Data Script
# 在文件系统准备就绪后尽早设置 I/O 调度器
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

# 配置文件路径
CONFIG_FILE="$MODDIR/config/io-scheduler.conf"

# 主程序
main() {
    log -p i -t io-scheduler "[post-fs-data] 启动 I/O 调度器设置"
    
    # 获取配置的调度器
    local scheduler
    scheduler=$(get_configured_scheduler "$CONFIG_FILE" "kyber")
    
    # 应用调度器设置
    set_scheduler "$scheduler" > /dev/null
    
    log -p i -t io-scheduler "[post-fs-data] I/O 调度器设置完成：$scheduler"
}

# 执行主程序
main
