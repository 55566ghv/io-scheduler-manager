#!/system/bin/sh
# =============================================================================
# I/O Scheduler Manager - Web API
# 提供 WebUI 所需的 API 接口
# =============================================================================

SCRIPT_DIR=${0%/*}
MODDIR="${MODDIR:-$SCRIPT_DIR/..}"
CONFIG_FILE="$MODDIR/config/io-scheduler.conf"

# 设置 HTTP 响应头
set_content_type() {
    echo "Content-Type: application/json"
    echo ""
}

# 获取当前调度器状态
get_status() {
    local current_scheduler=""
    local device_count=0
    
    # 从配置文件获取当前调度器
    if [ -f "$CONFIG_FILE" ]; then
        current_scheduler=$(grep "^scheduler=" "$CONFIG_FILE" 2>/dev/null | cut -d '=' -f 2 | tr -d '[:space:]')
    fi
    
    # 统计块设备数量
    for queue in /sys/block/*/queue; do
        if [ -d "$queue" ]; then
            device_count=$((device_count + 1))
        fi
    done
    
    cat << EOF_STATUS
{
  "current_scheduler": "${current_scheduler:-kyber}",
  "device_count": $device_count,
  "module_version": "v1.1"
}
EOF_STATUS
}

# 获取可用的调度器列表
get_schedulers() {
    local current_scheduler=""
    local schedulers_str=""
    
    # 从配置文件获取当前调度器
    if [ -f "$CONFIG_FILE" ]; then
        current_scheduler=$(grep "^scheduler=" "$CONFIG_FILE" 2>/dev/null | cut -d '=' -f 2 | tr -d '[:space:]')
    fi
    
    # 获取第一个非 loop 设备的可用调度器
    local first_device
    first_device=$(ls /sys/block/ 2>/dev/null | grep -v '^loop' | head -1)
    
    if [ -n "$first_device" ]; then
        local scheduler_file="/sys/block/$first_device/queue/scheduler"
        if [ -f "$scheduler_file" ]; then
            schedulers_str=$(cat "$scheduler_file" 2>/dev/null | sed 's/\[//g' | sed 's/\]//g' | tr '\n' ' ')
        fi
    fi
    
    # 如果没有获取到，使用默认列表
    if [ -z "$schedulers_str" ]; then
        schedulers_str="none mq-deadline kyber bfq"
    fi
    
    # 构建 JSON 数组
    echo "{\"schedulers\": ["
    local first=true
    for scheduler in $schedulers_str; do
        if [ -n "$scheduler" ]; then
            if [ "$first" = true ]; then
                first=false
            else
                echo ","
            fi
            printf '"%s"' "$scheduler"
        fi
    done
    printf '], "current": "%s"}\n' "${current_scheduler:-kyber}"
}

# 应用新的调度器
apply_scheduler() {
    local scheduler=""
    
    # 从 POST 数据中读取调度器
    while read -r line; do
        if echo "$line" | grep -q "scheduler="; then
            scheduler=$(echo "$line" | cut -d '=' -f 2 | tr -d '[:space:]')
            break
        fi
    done
    
    if [ -z "$scheduler" ]; then
        echo '{"success": false, "message": "未指定调度器"}'
        return 1
    fi
    
    # 验证调度器名称
    case "$scheduler" in
        none|mq-deadline|kyber|bfq)
            ;;
        *)
            echo "{\"success\": false, \"message\": \"无效的调度器：$scheduler\"}"
            return 1
            ;;
    esac
    
    # 更新配置文件
    local config_dir
    config_dir=$(dirname "$CONFIG_FILE")
    
    if [ ! -d "$config_dir" ]; then
        mkdir -p "$config_dir"
    fi
    
    if [ -f "$CONFIG_FILE" ]; then
        if grep -q "^scheduler=" "$CONFIG_FILE"; then
            # 使用临时文件避免 sed -i 的问题
            local temp_file
            temp_file=$(mktemp)
            if sed "s/^scheduler=.*/scheduler=$scheduler/" "$CONFIG_FILE" > "$temp_file"; then
                mv "$temp_file" "$CONFIG_FILE"
            else
                rm -f "$temp_file"
                echo '{"success": false, "message": "更新配置文件失败"}'
                return 1
            fi
        else
            echo "scheduler=$scheduler" >> "$CONFIG_FILE"
        fi
    else
        cat > "$CONFIG_FILE" << CONF
# I/O Scheduler Manager Configuration
scheduler=$scheduler
enabled=true
CONF
    fi
    
    # 立即应用调度器
    local success_count=0
    local total_count=0
    
    for queue in /sys/block/*/queue; do
        if [ -d "$queue" ]; then
            local scheduler_file="$queue/scheduler"
            if [ -f "$scheduler_file" ]; then
                total_count=$((total_count + 1))
                if echo "$(cat "$scheduler_file" 2>/dev/null)" | grep -q "$scheduler"; then
                    if echo "$scheduler" > "$scheduler_file" 2>/dev/null; then
                        success_count=$((success_count + 1))
                    fi
                fi
            fi
        fi
    done
    
    echo "{\"success\": true, \"message\": \"成功应用到 $success_count/$total_count 设备\"}"
}

# 主程序
main() {
    local request_method="${REQUEST_METHOD:-GET}"
    local path_info="${PATH_INFO:-/}"
    
    set_content_type
    
    case "$path_info" in
        "/status")
            get_status
            ;;
        "/schedulers")
            get_schedulers
            ;;
        "/apply")
            if [ "$request_method" = "POST" ]; then
                apply_scheduler
            else
                echo '{"success": false, "message": "只支持 POST 请求"}'
            fi
            ;;
        *)
            echo '{"success": false, "message": "无效的 API 端点"}'
            ;;
    esac
}

# 执行主程序
main
