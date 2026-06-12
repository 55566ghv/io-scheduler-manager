#!/system/bin/sh
# =============================================================================
# I/O Scheduler Manager - Uninstall Script
# 模块卸载脚本
# =============================================================================

SCRIPT_DIR=${0%/*}
MODDIR="${MODDIR:-$SCRIPT_DIR}"

# 加载公共库
if [ -f "$MODDIR/lib/common.sh" ]; then
    . "$MODDIR/lib/common.sh"
else
    log -p w -t io-scheduler "无法加载公共库：$MODDIR/lib/common.sh"
fi

# PID 文件路径
WEBSERVER_PID_FILE="$MODDIR/webserver.pid"

# 主程序
main() {
    log -p i -t io-scheduler "[uninstall] 开始卸载 I/O 调度器管理器"
    
    # 停止 WebUI 服务
    stop_webserver "$WEBSERVER_PID_FILE"
    
    # 注意：不清除配置文件，以便重新安装时保留用户设置
    log -p i -t io-scheduler "[uninstall] I/O 调度器管理器卸载完成"
}

# 执行主程序
main
