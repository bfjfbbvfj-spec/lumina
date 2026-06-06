#!/bin/bash
# lib/flash.sh - Lumina 刷写模块 v5.2

verify_bl_unlocked() {
    fastboot devices 2>/dev/null | grep -q "fastboot" || return 0
    ui_warn "感应封印状态..."
    local bl_state
    bl_state=$(fastboot getvar unlocked 2>&1 | grep -oE "(yes|no)" | head -1)
    [[ "$bl_state" != "no" ]] && { ui_success "封印已解除~"; return 0; }
    echo -e "\n${COLOR_DANGER}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${COLOR_RESET}"
    echo -e "${COLOR_DANGER}✧ 警告：封印尚未解除！强行注入光芒会引发崩坏！✧${COLOR_RESET}"
    echo -e "${COLOR_DANGER}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${COLOR_RESET}"
    ui_pause; return 1
}

core_fastboot_flash() {
    local partition=$1 extra_args=$2 img_path clean_path
    ui_header "光之注入 [${partition}]"
    verify_bl_unlocked || return
    fastboot devices 2>/dev/null | grep -q "fastboot" || { ui_error "无法连接设备！"; ui_pause; return; }

    read -p "将镜像文件拖入光芒之中: " img_path
    clean_path=$(sanitize_path "$img_path") || { ui_pause; return; }
    [ ! -f "$clean_path" ] && { ui_error "$MSG_FILE_NOT_FOUND"; ui_pause; return; }

    confirm_destructive "将 $(basename "$clean_path") 写入分区 ${partition}" || { sleep 1; return; }
    run_step "注入" "Fastboot 刷入 ${partition}" fastboot flash "${partition}" ${extra_args} "$clean_path"
    [ $? -eq 0 ] && { ui_success "光芒注入成功！"; sleep 2; } || { ui_error "光芒被折射了..."; ui_pause; }
}

core_qdl_engine() {
    ui_header "沉睡唤醒仪式 (9008): $3"
    confirm_destructive "QDL 刷写: $3\n  固件目录: $1\n  XML: $2" || { sleep 1; return; }

    (
        cd "$1" || exit 1
        run_step "唤醒" "QDL 刷写" qdl --storage ufs "$PROG_FILE" "$2" "$PATCH_FILE"
    )
    local ret=$?

    [ $ret -eq 0 ] && { ui_success "沉睡唤醒成功！"; sleep 2; } || { ui_error "唤醒失败..."; ui_pause; }
}