#!/usr/bin/env bash
# lumina.sh - Lumina 光之魔法终端 v5.3 (Final)

set -eo pipefail
umask 077

SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
LIB_DIR="${SCRIPT_DIR}/lib"
DATA_DIR="${SCRIPT_DIR}/data"
LOG_DIR="${SCRIPT_DIR}/logs"

LOG_FILE="${LOG_DIR}/lumina_$(date +%Y%m%d_%H%M%S).log"

safe_source() {
    local file="$1" perm group_perm other_perm
    [ -f "$file" ] || ui_fatal "模块缺失: $file"
    perm=$(stat -c %a "$file")
    group_perm="${perm:1:1}"
    other_perm="${perm:2:1}"
    if [[ "$group_perm" =~ [2367] ]] || [[ "$other_perm" =~ [2367] ]]; then
        ui_fatal "模块文件权限不安全 (组/其他可写): $file ($perm)"
    fi
    source "$file"
}

safe_source "${LIB_DIR}/ui.sh"
safe_source "${LIB_DIR}/safety.sh"
safe_source "${LIB_DIR}/flash.sh"
safe_source "${LIB_DIR}/backup.sh"
safe_source "${LIB_DIR}/download.sh"
safe_source "${LIB_DIR}/root.sh"
safe_source "${LIB_DIR}/module.sh"
safe_source "${LIB_DIR}/logger.sh"

declare -gA CONFIG=()

load_device_config() {
    local config_file="${1:-${DATA_DIR}/device.conf}"
    [ -f "$config_file" ] || ui_fatal "设备配置文件不存在: $config_file"

    local perm group_perm other_perm
    perm=$(stat -c %a "$config_file")
    group_perm="${perm:1:1}"
    other_perm="${perm:2:1}"
    if [[ "$group_perm" =~ [2367] ]] || [[ "$other_perm" =~ [2367] ]]; then
        ui_fatal "配置文件权限不安全 (组/其他可写): $config_file ($perm)"
    fi

    local key value
    while IFS='=' read -r key value || [ -n "$key" ]; do
        [[ "$key" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || continue
        value="${value#"${value%%[![:space:]]*}"}"
        value="${value%"${value##*[![:space:]]}"}"
        value="${value#\"}"; value="${value%\"}"
        value="${value#\'}"; value="${value%\'}"
        CONFIG["$key"]="$value"
    done < "$config_file"
}
load_device_config

init_logger

if [ "$EUID" -ne 0 ]; then
    exec sudo -H \
        PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" \
        "$0" "$@"
fi

acquire_lock
register_trap

REAL_USER="${SUDO_USER:-${USER:-root}}"
REAL_HOME="$(getent passwd "$REAL_USER" | cut -d: -f6)"
[ -z "$REAL_HOME" ] && REAL_HOME="$HOME"

validate_subpath() {
    local base="$1" sub="$2" resolved
    base="${base%/}"
    resolved="$(realpath -m "${base}/${sub}" 2>/dev/null)" || return 1
    [[ "$resolved" == "$base" || "$resolved" == "${base}/"* ]] || return 1
    printf "%s\n" "$resolved"
}

OFFICIAL_FW_DIR="${CONFIG[OFFICIAL_FW_DIR]:-}"
ROOT_FW_DIR="${CONFIG[ROOT_FW_DIR]:-}"
APK_DIR_NAME="${CONFIG[APK_DIR_NAME]:-apks}"
BACKUP_DIR_NAME="${CONFIG[BACKUP_DIR_NAME]:-backups}"

resolved_official="$(validate_subpath "$REAL_HOME" "$OFFICIAL_FW_DIR")"
[ -z "$resolved_official" ] && ui_fatal "非法固件路径: $OFFICIAL_FW_DIR"
OFFICIAL_PATH="${resolved_official}/pk/"

resolved_root="$(validate_subpath "$REAL_HOME" "$ROOT_FW_DIR")"
[ -z "$resolved_root" ] && ui_fatal "非法 ROOT 路径: $ROOT_FW_DIR"
ROOT_PATH="${resolved_root}/"

resolved_backup="$(validate_subpath "$REAL_HOME" "$BACKUP_DIR_NAME")"
[ -z "$resolved_backup" ] && ui_fatal "非法备份路径: $BACKUP_DIR_NAME"
BACKUP_PATH="${resolved_backup}/"

APK_FOLDER="${ROOT_PATH}${APK_DIR_NAME}/"

mkdir -p "$APK_FOLDER" "$BACKUP_PATH"
chown -R "$REAL_USER:$REAL_USER" "$APK_FOLDER" "$BACKUP_PATH" 2>/dev/null || true

PROG_FILE="${CONFIG[PROG_FILE]:-}"
PATCH_FILE="${CONFIG[PATCH_FILE]:-}"
OFFICIAL_XML="${CONFIG[OFFICIAL_XML]:-}"
ROOT_XML="${CONFIG[ROOT_XML]:-}"

SINGLE_SLOT_PARTITIONS=()
AB_PARTITIONS=()
while IFS='=' read -r key val || [ -n "$key" ]; do
    [[ "$key" =~ ^(SINGLE_SLOT_PARTITIONS|AB_PARTITIONS)$ ]] || continue
    val="${val#\"}"; val="${val%\"}"; val="${val#\'}"; val="${val%\'}"
    case "$key" in
        SINGLE_SLOT_PARTITIONS) IFS=' ' read -ra SINGLE_SLOT_PARTITIONS <<< "$val" ;;
        AB_PARTITIONS) IFS=' ' read -ra AB_PARTITIONS <<< "$val" ;;
    esac
done < "${DATA_DIR}/device.conf"

NET_STATUS=0
LAST_NET_CHECK=0

for cmd in curl unzip grep sed jq adb fastboot qdl; do
    command -v "$cmd" &>/dev/null || { ui_error "缺少光之媒介: $cmd"; ui_warn "请吟唱: sudo dnf install -y $cmd"; exit 1; }
done

validate_files() {
    local dir="$1" prog="$2" xml="$3" patch="$4"
    [ -d "$dir" ] && [ -f "${dir}/${prog}" ] && [ -f "${dir}/${xml}" ] && [ -f "${dir}/${patch}" ] \
        && [ -s "${dir}/${prog}" ] && [ -s "${dir}/${xml}" ] && [ -s "${dir}/${patch}" ] \
        && [ -r "${dir}/${prog}" ] && [ -r "${dir}/${xml}" ] && [ -r "${dir}/${patch}" ]
}

cached_network_check() {
    local now; now=$(date +%s)
    [ $((now - LAST_NET_CHECK)) -le 300 ] && return
    check_network_and_urls
    LAST_NET_CHECK=$now
}

check_network_and_urls() {
    curl -I -s --connect-timeout 3 "https://api.github.com" >/dev/null || { NET_STATUS=1; return 1; }
    local code
    code=$(curl -o /dev/null -s -w "%{http_code}" --connect-timeout 3 \
        "https://nightly.link/ReSukiSU/ReSukiSU/workflows/build-manager/main/Manager-release.zip")

    if [ "$code" = "200" ] || [ "$code" = "302" ]; then
        NET_STATUS=0
        return 0
    fi

    NET_STATUS=2
    return 2
}

check_devices() {
    ui_header "感知设备"
    echo -e "${COLOR_ACCENT}[ADB]:${COLOR_RESET}"; adb devices 2>/dev/null
    echo -e "\n${COLOR_ACCENT}[Fastboot]:${COLOR_RESET}"; fastboot devices 2>/dev/null
    if fastboot devices 2>/dev/null | grep -q "fastboot"; then
        echo -e "${COLOR_WARN}[封印]: $(fastboot getvar unlocked 2>&1 | grep unlocked)${COLOR_RESET}"
    fi
    echo -e "\n${COLOR_ACCENT}[9008]:${COLOR_RESET}"
    lsusb 2>/dev/null | grep -iE "Qualcomm|9008" || echo -e "${COLOR_DANGER}${MSG_NO_9008}${COLOR_RESET}"
    sleep 3
}

fastboot_submenu() {
    while true; do
        clear; ui_header "光之镜像注入阵"
        echo -e " 1. boot  2. init_boot  3. vendor_boot  4. vbmeta  5. recovery  6. 自定义  7. 返回"
        ui_separator; read -p "选择 [1-7]: " fb_choice
        case $fb_choice in
            1) core_fastboot_flash "boot" ;;
            2) core_fastboot_flash "init_boot" ;;
            3) core_fastboot_flash "vendor_boot" ;;
            4) core_fastboot_flash "vbmeta" "--disable-verity --disable-verification" ;;
            5) core_fastboot_flash "recovery" ;;
            6)
                read -p "分区名: " p
                [[ "$p" =~ ^[a-zA-Z0-9_]+$ ]] || { ui_error "非法的分区名格式"; sleep 1; continue; }
                core_fastboot_flash "$p"
                ;;
            7) return ;;
            *) ui_error "$MSG_INVALID_CHOICE"; sleep 1 ;;
        esac
    done
}

while true; do
    clear
    OFFICIAL_STATUS=0; validate_files "$OFFICIAL_PATH" "$PROG_FILE" "$OFFICIAL_XML" "$PATCH_FILE" || OFFICIAL_STATUS=$?
    ROOT_STATUS=0; validate_files "$ROOT_PATH" "$PROG_FILE" "$ROOT_XML" "$PATCH_FILE" || ROOT_STATUS=$?
    cached_network_check

    ui_banner; ui_separator
    echo -e " 1. 感知设备        2. 变身姿态(Fastboot)  3. 沉睡姿态(9008)"
    echo -e " 4. 光之注入阵      5. 唤醒至系统"
    [ $OFFICIAL_STATUS -eq 0 ] && echo -e " 6. [沉睡唤醒] 官方光芒 ($(ui_status_ready))" || echo -e " 6. [沉睡唤醒] 官方光芒 ($(ui_status_missing))"
    [ $ROOT_STATUS -eq 0 ] && echo -e " 7. [沉睡唤醒] 解放之光 ($(ui_status_ready))" || echo -e " 7. [沉睡唤醒] 解放之光 ($(ui_status_missing))"
    [ $NET_STATUS -eq 0 ] && echo -e " 8. ✦ 光之觉醒 ROOT ($(ui_status_net_ok))" || echo -e " 8. ✦ 光之觉醒 ROOT ($(ui_status_net_down))"
    echo -e " 9. 光之守护(备份)  10. ✦ 光之共鸣(模块)  0. 收回光芒"
    ui_separator

    read -p "指引 Lumina 的方向 [0-9]: " choice
    case $choice in
        1) check_devices ;;
        2) adb reboot bootloader ;;
        3) adb reboot edl ;;
        4) fastboot_submenu ;;
        5) fastboot reboot ;;
        6) [ $OFFICIAL_STATUS -eq 0 ] && core_qdl_engine "$OFFICIAL_PATH" "$OFFICIAL_XML" "官方光芒" || { ui_error "$MSG_MISSING_FILE"; sleep 1; } ;;
        7) [ $ROOT_STATUS -eq 0 ] && core_qdl_engine "$ROOT_PATH" "$ROOT_XML" "解放之光" || { ui_error "$MSG_MISSING_FILE"; sleep 1; } ;;
        8) [ $NET_STATUS -eq 0 ] && auto_root_pipeline || { ui_error "$MSG_NETWORK_DOWN"; sleep 1; } ;;
        9) backup_critical_partitions ;;
        10) install_module ;;
        0) exit 0 ;;
        *) ui_error "$MSG_INVALID_CHOICE"; sleep 1 ;;
    esac
done