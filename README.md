# ✦ Lumina 光之魔法终端 v5.3

> "以光之名，唤醒沉睡的灵魂。"

面向 Qualcomm 平台 Android 设备的全自动刷机工具。终端交互式菜单，集固件刷写、ROOT、分区备份、模块下载于一体。

## 功能

- **光之注入** — Fastboot 刷写（boot / init_boot / vendor_boot / vbmeta / recovery）
- **沉睡唤醒** — 9008 (EDL) 深度刷写（QDL 引擎）
- **光之觉醒** — 全自动 ROOT 流水线（支持 6 种管理器，自动分区匹配）
- **光之守护** — A/B 槽位自适应关键分区备份（persist / modem / dsp 等 8 分区）
- **光之共鸣** — 预设模块下载（5 个常用模块，自动拉取最新版本）
- **多层安全** — 随机确认码 / flock 并发锁 / 输入消毒 / trap 退出清理 / Zip Slip 防御

## 安装

### 方式一：自解压包（推荐）

sudo dnf install -y makeself
./build.sh 5.3
./lumina-v5.3.run

### 方式二：直接运行

git clone https://github.com/bfjfbbvfj-spec/lumina.git
cd lumina
sudo ./lumina.sh

## 依赖

Fedora: sudo dnf install -y android-tools qdl curl jq unzip
Debian/Ubuntu: sudo apt install -y adb fastboot qdl curl jq unzip

## 启动

sudo lumina

## 自定义设备配置

编辑 data/device.conf，修改 DEVICE_MODEL、路径和分区映射。

## 安全声明

本项目通过了 8 轮严格的安全审查（路径注入 / 环境劫持 / TOCTOU / 命令注入 / Zip Slip / 随机数绕过 / 作用域崩溃 / 输出流污染）

## 许可证

MIT License

Lumina — 愿光芒指引你的每一次刷机。✦
