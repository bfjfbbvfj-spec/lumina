# Lumina 使用指南

## 启动

sudo lumina
# 或
sudo ~/.local/bin/lumina

## 主菜单

 1. 感知设备        → 查看 ADB / Fastboot / 9008 状态
 2. 变身姿态        → 重启到 Fastboot
 3. 沉睡姿态        → 重启到 9008 (EDL)
 4. 光之注入阵      → Fastboot 刷写分区
 5. 唤醒至系统      → Fastboot 重启回系统
 6. 官方光芒        → 9008 刷入官方固件
 7. 解放之光        → 9008 刷入 ROOT 解锁包
 8. 光之觉醒        → 全自动 ROOT
 9. 光之守护        → 关键分区备份
10. 光之共鸣        → 预设模块下载
 0. 收回光芒        → 退出

## 前置准备

### 1. 解锁 BL 锁
不同品牌解锁方式不同，请自行搜索教程。解锁后设备会恢复出厂设置。

### 2. 开启 USB 调试
设置 → 关于手机 → 连续点击版本号 → 开发者选项 → USB 调试。

### 3. 准备固件
将官方固件放入 ~/下载/U880_B14_V3.0L.1_0311/images/，包含：
- prog_firehose_ddr.elf
- rawprogram_all.xml
- patch0.xml
- boot.img 或 init_boot.img

### 4. ADB 授权
第一次连接时，手机上会弹出「允许 USB 调试」弹窗。
如果 Lumina 提示找不到设备，执行：
sudo adb kill-server
sudo adb start-server
sudo adb devices
# 看手机屏幕，点击「允许」

## 全自动 ROOT 流程

### 第一步：启动光之觉醒
主菜单选 8。

### 第二步：选择管理器
1) KernelSU 官方       → 修补 init_boot
2) KernelSU-Next       → 修补 init_boot
3) SukiSU-Ultra        → 修补 init_boot
4) ReSukiSU (每日)     → 修补 init_boot
5) FolkPatch           → 修补 boot
6) APatch 官方         → 修补 boot

Lumina 会自动匹配分区，不需要手动选择。

### 第三步：选择镜像来源
- 模式一（自动匹配）：使用官方固件目录中的镜像
- 模式二（自定义路径）：手动指定镜像文件路径

### 第四步：修补
Lumina 推送镜像到手机后，打开管理器 App：
1. 点击「安装」或「修补」
2. 选择 /sdcard/Download/boot.img（或 init_boot.img）
3. 等待修补完成

### 第五步：刷入
- 试探注入（推荐首次使用）：临时启动，重启后恢复
- 永久烙印：直接写入分区

## 分区备份

主菜单选 9。自动备份以下分区：
- persist  — 传感器校准、WiFi/蓝牙 MAC
- modem  — 基带
- dsp  — 音频处理
- devcfg  — 设备配置
- keymaster  — 密钥管理
- abl  — 启动引导
- xbl — 扩展引导
- tz — 可信执行环境

备份存储路径：~/backups/YYYYMMDD_HHMMSS/

## 9008 刷写

1. 手机进入 9008 模式（关机 + 组合键连接电脑）
2. 确认 lsusb 能看到 Qualcomm 9008 设备
3. 选 6（官方固件）或 7（解锁包）
4. 输入确认码，等待完成

## 模块下载

主菜单选 10，显示预设模块列表：
1. YuriKey
2. ZygiskNext
3. PlayIntegrityFork
4. TrickyStore
5. Vector

选择模块后自动下载并推送到手机 Download 目录，
然后在管理器 App 中手动安装。

## 常见问题

### 提示「封印尚未解除」
BL 锁未解锁。请先解锁 BL。

### 提示「无法感知设备存在」
1. 检查 USB 线是否连接
2. sudo adb devices 看状态
3. 如果是 offline，重新插拔 USB 线
4. 如果是 unauthorized，看手机屏幕点授权

### 备份失败
确认管理器 App 中已授予 ADB Shell Root 权限。

### qdl 找不到设备
sudo dnf install -y qdl
# 如果已安装，检查 udev 规则

### 如何卸载 Lumina
rm -rf ~/.lumina ~/.local/bin/lumina
sudo rm -f /var/lock/lumina.lock

## 日志
日志文件存储在 ~/.lumina/logs/，权限 700。
查看方式：
sudo cat ~/.lumina/logs/lumina_*.log