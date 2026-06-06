#!/bin/bash
# lib/safety.sh - Lumina 安全模块 v5.2

sanitize_path() {
    local raw="$1"
    raw="${raw//[\'\"]/}"

    if [[ "$raw" =~ [[:cntrl:]\\] ]] || [[ "$raw" =~ [\;\|\&\`\$\(\)\<\>\{\}\[\]\!\#] ]]; then
        ui_error "路径包含非法字符，已被结界拒绝: $raw"
        return 1
    fi

    printf "%s\n" "$raw"
}

confirm_destructive() {
    local action_desc="$1" code
    code=$(head -c 8 /dev/urandom 2>/dev/null | base64 | tr -dc 'A-Za-z' | head -c 4)
    if [ ${#code} -ne 4 ]; then
        ui_fatal "安全随机数生成失败，拒绝执行破坏性操作。"
    fi

    echo ""
    log "${COLOR_DANGER}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${COLOR_RESET}"
    log "${COLOR_DANGER}✧ 结界警告：即将执行破坏性操作 ✧${COLOR_RESET}"
    log "${COLOR_WARN}  ${action_desc}${COLOR_RESET}"
    log "${COLOR_DANGER}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${COLOR_RESET}"
    log "${COLOR_PRIMARY}  请输入确认码以打破结界: ${COLOR_RESET}${COLOR_DANGER}${code}${COLOR_RESET}"
    read -p "  > " input
    [ "$input" = "$code" ] && return 0
    ui_warn "确认码错误，操作已取消。"
    return 1
}

readonly LOCK_FILE="/var/lock/lumina.lock"

acquire_lock() {
    if [ ! -d "/var/lock" ]; then
        ui_fatal "系统锁目录 /var/lock 不存在，无法保证并发安全。"
    fi

    exec 200>"$LOCK_FILE"
    if ! flock -n 200; then
        ui_error "已有另一个 Lumina 正在运行，光芒无法分叉..."
        exit 1
    fi

    echo "$$" >&200
}

TMP_DIR_DEVICE="/data/local/tmp/lumina_$$"

register_trap() {
    cleanup() {
        trap - SIGINT SIGTERM EXIT
        echo ""
        echo -e "\e[1;33m◈ 检测到中断信号，正在收回光芒...\e[0m"

        timeout 2 adb shell "su -c 'rm -rf ${TMP_DIR_DEVICE}'" 2>/dev/null || true
        [ -n "${APK_FOLDER:-}" ] && rm -rf "${APK_FOLDER}/extracted_tmp" 2>/dev/null

        if command -v fastboot &>/dev/null && fastboot devices 2>/dev/null | grep -q "fastboot"; then
            echo -e "\e[1;33m◈ 尝试引导设备回到系统...\e[0m"
            timeout 5 fastboot reboot 2>/dev/null || true
        fi

        flock -u 200 2>/dev/null
        rm -f "$LOCK_FILE"
        echo -e "\e[1;35m光芒消散... 要再次召唤我哦。Lumina 永远在这里等你 ✨\e[0m"
        exit 0
    }
    trap cleanup SIGINT SIGTERM EXIT
}

clear_old_tmp() {
    timeout 2 adb shell "su -c 'rm -rf /data/local/tmp/lumina_*'" 2>/dev/null || true
}

harden_permissions() {
    local target_dir="${1:-$SCRIPT_DIR}"

    find "$target_dir" -type l -delete 2>/dev/null

    chown -R root:root "$target_dir" 2>/dev/null || true

    find -P "$target_dir" -type f \( -name "*.sh" -o -name "*.conf" \) -exec chmod 600 {} \;
    chmod 700 "$target_dir/lumina.sh" 2>/dev/null || true

    mkdir -p "$target_dir/logs"
    chmod 700 "$target_dir/logs"
    chown root:root "$target_dir/logs" 2>/dev/null || true
}