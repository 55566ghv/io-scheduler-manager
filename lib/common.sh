#!/system/bin/sh
# =============================================================================
# I/O Scheduler Manager - Common Library
# 提供通用函数供其他脚本使用
# =============================================================================

# 获取模块目录（支持相对路径解析）
get_moddir() {
    local script_path="${1:-${0%/*}}"
    if [ -n "$MODDIR" ]; then
        echo "$MODDIR"
    else
        echo "$script_path"
    fi
}

# 获取配置的调度器
# 参数：$1 - 配置文件路径
# 返回：调度器名称，如果配置无效则返回默认值
get_configured_scheduler() {
    local config_file="$1"
    local default_scheduler="${2:-kyber}"
    
    if [ ! -f "$config_file" ]; then
        log -p w -t io-scheduler "配置文件不存在：$config_file，使用默认值：$default_scheduler"
        echo "$default_scheduler"
        return
    fi
    
    local scheduler
    scheduler=$(grep "^scheduler=" "$config_file" 2>/dev/null | cut -d '=' -f 2 | tr -d '[:space:]')
    
    if [ -z "$scheduler" ]; then
        log -p w -t io-scheduler "配置文件中未找到 scheduler 设置，使用默认值：$default_scheduler"
        echo "$default_scheduler"
        return
    fi
    
    # 验证调度器名称是否合法
    case "$scheduler" in
        none|mq-deadline|kyber|bfq)
            echo "$scheduler"
            ;;
        *)
            log -p w -t io-scheduler "无效的调度器：$scheduler，使用默认值：$default_scheduler"
            echo "$default_scheduler"
            ;;
    esac
}

# 获取所有块设备的队列路径
# 输出：每行一个队列路径
get_block_devices() {
    for queue in /sys/block/*/queue; do
        if [ -d "$queue" ]; then
            echo "$queue"
        fi
    done
}

# 统计块设备数量
# 返回：设备数量
count_block_devices() {
    local count=0
    for queue in $(get_block_devices); do
        count=$((count + 1))
    done
    echo "$count"
}

# 设置 I/O 调度器
# 参数：$1 - 调度器名称
# 返回：成功设置的设备数/总设备数
set_scheduler() {
    local scheduler="$1"
    local success_count=0
    local total_count=0
    local failed_devices=""
    
    for queue in $(get_block_devices); do
        local scheduler_file="$queue/scheduler"
        if [ -f "$scheduler_file" ]; then
            total_count=$((total_count + 1))
            
            # 检查调度器是否在该设备的支持列表中
            local supported_schedulers
            supported_schedulers=$(cat "$scheduler_file" 2>/dev/null)
            
            if echo "$supported_schedulers" | grep -q "$scheduler"; then
                if echo "$scheduler" > "$scheduler_file" 2>/dev/null; then
                    success_count=$((success_count + 1))
                else
                    local device_name
                    device_name=$(dirname "$queue")
                    log -p w -t io-scheduler "设置调度器失败：$scheduler @ $device_name"
                    failed_devices="$failed_devices $device_name"
                fi
            else
                local device_name
                device_name=$(dirname "$queue")
                log -p w -t io-scheduler "调度器不支持：$scheduler @ $device_name"
                failed_devices="$failed_devices $device_name(unsupported)"
            fi
        fi
    done
    
    log -p i -t io-scheduler "设置调度器 [$scheduler]: $success_count/$total_count 设备成功"
    
    if [ -n "$failed_devices" ]; then
        log -p w -t io-scheduler "失败的设备:$failed_devices"
    fi
    
    echo "$success_count/$total_count"
}

# 获取第一个可用设备的调度器列表
# 返回：空格分隔的调度器列表
get_available_schedulers() {
    local first_device
    first_device=$(ls /sys/block/ 2>/dev/null | grep -v '^loop' | head -1)
    
    if [ -n "$first_device" ]; then
        local scheduler_file="/sys/block/$first_device/queue/scheduler"
        if [ -f "$scheduler_file" ]; then
            cat "$scheduler_file" 2>/dev/null | sed 's/\[//g' | sed 's/\]//g' | tr '\n' ' '
            return
        fi
    fi
    
    # 默认调度器列表
    echo "none mq-deadline kyber bfq"
}

# 更新配置文件中的调度器设置
# 参数：$1 - 配置文件路径, $2 - 新的调度器值
# 返回：0 表示成功，非 0 表示失败
update_config_file() {
    local config_file="$1"
    local new_scheduler="$2"
    
    # 验证调度器名称
    case "$new_scheduler" in
        none|mq-deadline|kyber|bfq)
            ;;
        *)
            log -p e -t io-scheduler "无效的调度器值：$new_scheduler"
            return 1
            ;;
    esac
    
    local config_dir
    config_dir=$(dirname "$config_file")
    
    # 创建目录（如果不存在）
    if [ ! -d "$config_dir" ]; then
        if ! mkdir -p "$config_dir"; then
            log -p e -t io-scheduler "无法创建配置目录：$config_dir"
            return 1
        fi
    fi
    
    # 创建或更新配置文件
    if [ -f "$config_file" ]; then
        if grep -q "^scheduler=" "$config_file"; then
            # 使用临时文件避免 sed -i 在某些系统上的问题
            local temp_file
            temp_file=$(mktemp)
            if sed "s/^scheduler=.*/scheduler=$new_scheduler/" "$config_file" > "$temp_file"; then
                mv "$temp_file" "$config_file"
                log -p i -t io-scheduler "配置文件已更新：scheduler=$new_scheduler"
                return 0
            else
                rm -f "$temp_file"
                log -p e -t io-scheduler "更新配置文件失败"
                return 1
            fi
        else
            # 添加 scheduler 配置项
            echo "scheduler=$new_scheduler" >> "$config_file"
            log -p i -t io-scheduler "配置文件已添加 scheduler 项：$new_scheduler"
            return 0
        fi
    else
        # 创建新配置文件
        cat > "$config_file" << EOF
# I/O Scheduler Manager Configuration
scheduler=$new_scheduler
enabled=true
EOF
        log -p i -t io-scheduler "配置文件已创建：$config_file"
        return 0
    fi
}

# 设置文件和目录权限
# 参数：$1 - 模块目录路径
set_permissions() {
    local moddir="$1"
    
    # 配置文件权限
    if [ -f "$moddir/config/io-scheduler.conf" ]; then
        chmod 644 "$moddir/config/io-scheduler.conf"
        log -p i -t io-scheduler "设置配置文件权限：644"
    fi
    
    # 服务脚本权限
    if [ -f "$moddir/service.d/io-scheduler-service.sh" ]; then
        chmod 755 "$moddir/service.d/io-scheduler-service.sh"
        log -p i -t io-scheduler "设置服务脚本权限：755"
    fi
    
    # WebUI 脚本权限
    if [ -f "$moddir/webroot/api.sh" ]; then
        chmod 755 "$moddir/webroot/api.sh"
        log -p i -t io-scheduler "设置 API 脚本权限：755"
    fi
    
    # 主脚本权限
    for script in service.sh post-fs-data.sh uninstall.sh; do
        if [ -f "$moddir/$script" ]; then
            chmod 755 "$moddir/$script"
        fi
    done
}

# 停止 Web 服务器
# 参数：$1 - PID 文件路径
stop_webserver() {
    local pid_file="$1"
    
    if [ -f "$pid_file" ]; then
        local pid
        pid=$(cat "$pid_file")
        if kill -0 "$pid" 2>/dev/null; then
            kill "$pid"
            log -p i -t io-scheduler "Web 服务器已停止 (PID: $pid)"
            rm -f "$pid_file"
            return 0
        else
            log -p w -t io-scheduler "Web 服务器进程不存在，清理 PID 文件"
            rm -f "$pid_file"
            return 0
        fi
    fi
    return 0
}
