# I/O Scheduler Manager

一个 KernelSU 模块，用于管理 Android 设备上的 I/O 调度器。

## 功能

1. **开机自动设置** - 在系统启动时自动应用配置的 I/O 调度器
2. **多调度器支持** - 支持以下调度器：
   - `none` - 无调度器，直接处理请求
   - `mq-deadline` - 延续传统 deadline 设计，适用于大多数场景
   - `kyber` - 低延迟调度器，适用于快速存储设备（默认）
   - `bfq` - 公平队列调度器，适用于桌面交互场景
3. **WebUI 管理界面** - 实时查看和更改 I/O 调度器
4. **模块化设计** - 使用公共库函数，代码可维护性高

## 项目结构

```
io-scheduler-manager/
├── lib/                    # 公共库
│   └── common.sh          # 通用函数库
├── config/                 # 配置文件
│   └── io-scheduler.conf  # 调度器配置
├── service.d/              # 服务脚本
│   └── io-scheduler-service.sh
├── customize.d/            # 安装脚本
│   └── install.sh
├── webroot/                # WebUI 文件
│   ├── index.html         # 管理界面
│   ├── api.sh             # API 接口
│   └── package.json
├── module.prop            # 模块属性
├── service.sh             # 服务启动脚本
├── post-fs-data.sh        # 早期启动脚本
└── uninstall.sh           # 卸载脚本
```

## 使用说明

### 安装

1. 下载模块 ZIP 文件
2. 在 KernelSU 中刷入模块
3. 重启设备

### 配置

#### 方法一：WebUI（推荐）

通过 KernelSU 的 WebUI 功能访问管理界面，可以：
- 查看当前调度器状态
- 查看块设备数量
- 选择并应用新的调度器

#### 方法二：配置文件

编辑 `/data/adb/modules/io.scheduler.manager/config/io-scheduler.conf`:

```bash
scheduler=kyber
enabled=true
```

### 调度器说明

| 调度器 | 适用场景 | 特点 |
|--------|----------|------|
| none | NVMe/高速存储 | 无额外开销，直接处理 |
| mq-deadline | 通用场景 | 平衡吞吐量和延迟 |
| kyber | 快速存储设备 | 低延迟，智能调节 |
| bfq | 交互式场景 | 公平分配带宽 |

## 技术细节

### 启动流程

1. **post-fs-data.sh** - 文件系统就绪后立即设置调度器
2. **service.sh** - 启动后台服务
3. **io-scheduler-service.sh** - 等待系统完全启动后再次应用设置

### 公共库函数

`lib/common.sh` 提供以下函数：

- `get_configured_scheduler()` - 获取配置的调度器
- `get_block_devices()` - 获取所有块设备路径
- `set_scheduler()` - 设置 I/O 调度器
- `get_available_schedulers()` - 获取设备支持的调度器列表
- `update_config_file()` - 更新配置文件
- `set_permissions()` - 设置文件权限
- `stop_webserver()` - 停止 Web 服务器

## 版本历史

### v1.1 (重构版)

- ✨ 新增公共库模块，提高代码复用性
- ✨ 改进错误处理和日志记录
- ✨ 优化 WebUI 界面样式和交互体验
- ✨ 增强配置文件更新的可靠性
- 🐛 修复调度器验证逻辑
- 📝 添加详细的代码注释

### v1.0

- 初始版本
- 基础 I/O 调度器管理功能
- WebUI 管理界面

## 许可证

MIT License

## 贡献

欢迎提交 Issue 和 Pull Request！
