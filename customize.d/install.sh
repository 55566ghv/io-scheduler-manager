#!/system/bin/sh
# =============================================================================
# I/O Scheduler Manager - Install Script
# 模块安装脚本
# =============================================================================

# 设置权限（递归）
set_perm_recursive $MODDIR 0 0 0755 0644

# 创建默认配置文件
CONFIG_DIR="$MODDIR/config"
CONFIG_FILE="$CONFIG_DIR/io-scheduler.conf"

if [ ! -f "$CONFIG_FILE" ]; then
    mkdir -p "$CONFIG_DIR"
    cat > "$CONFIG_FILE" << CONF
# I/O Scheduler Manager Configuration
scheduler=kyber
enabled=true
CONF
    log -p i -t io-scheduler "[install] 创建默认配置文件"
fi

# 设置配置文件权限
set_perm "$CONFIG_FILE" 0 0 0644

# 确保所有脚本具有执行权限
set_perm_recursive "$MODDIR/service.d" 0 0 0755 0755
set_perm_recursive "$MODDIR/customize.d" 0 0 0755 0755
set_perm_recursive "$MODDIR/lib" 0 0 0755 0644

# 设置主脚本执行权限
for script in service.sh post-fs-data.sh uninstall.sh; do
    if [ -f "$MODDIR/$script" ]; then
        set_perm "$MODDIR/$script" 0 0 0755
    fi
done

log -p i -t io-scheduler "[install] 模块安装完成"
