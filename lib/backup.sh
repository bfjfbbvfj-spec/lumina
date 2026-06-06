#!/bin/bash

# lib/backup.sh - Lumina 备份模块 v5.3 

backup_critical_partitions() {
    local target_dir="${BACKUP_PATH}$(date +%Y%m%d_%H%M%S)" slot p part_name is_single s
    ui_header "光之守护 · 分区备份"

    adb devices 2>/dev/null | grep -v "List" | grep -q "device" || { ui_error "无法感知设备"; ui_pause; return; }
    slot=$(adb shell getprop ro.boot.slot_suffix 2>/dev/null | tr -d '\r\n')
    ui_warn "当前光之槽位: ${slot:-无}"

    local parts=("${SINGLE_SLOT_PARTITIONS[@]}" "${AB_PARTITIONS[@]}")

    confirm_destructive "备份分区: ${parts[*]} 到 ${target_dir}" || { ui_pause; return; }

    mkdir -p "$target_dir"
    adb shell "su -c 'mkdir -p ${TMP_DIR_DEVICE}'" 2>/dev/null

    local total=${#parts[@]} idx=0
    for p in "${parts[@]}"; do
        idx=$((idx+1))
        part_name=$p; is_single=0
        for s in "${SINGLE_SLOT_PARTITIONS[@]}"; do [ "$p" = "$s" ] && { is_single=1; break; }; done
        [ $is_single -eq 0 ] && part_name="${p}${slot}"

        run_step "${idx}.1/${total}" "提取光之碎片 ${part_name}" \
            adb shell "su -c 'dd if=/dev/block/bootdevice/by-name/${part_name} of=${TMP_DIR_DEVICE}/${part_name}.img'" \
            || { ui_error "提取 ${part_name} 失败"; return 1; }

        run_step "${idx}.2/${total}" "拉取光之碎片 ${part_name}" \
            adb pull "${TMP_DIR_DEVICE}/${part_name}.img" "${target_dir}/" \
            || { ui_error "拉取 ${part_name} 失败"; return 1; }

        run_step "${idx}.3/${total}" "清理设备碎片 ${part_name}" \
            adb shell "su -c 'rm ${TMP_DIR_DEVICE}/${part_name}.img'" \
            || { ui_error "清理 ${part_name} 失败"; return 1; }
    done

    adb shell "su -c 'rm -rf ${TMP_DIR_DEVICE}'" 2>/dev/null
    chown -R "$REAL_USER:$REAL_USER" "$target_dir" 2>/dev/null
    echo -e "\n${COLOR_HIGHLIGHT}光之碎片已保存至: ${target_dir}${COLOR_RESET}"
    ui_pause
}