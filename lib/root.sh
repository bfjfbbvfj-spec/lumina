#!/bin/bash
# lib/root.sh - Lumina ROOT 流水线 v5.3

declare -gA MANAGER_PARTITION=(
    [1]="init_boot"
    [2]="init_boot"
    [3]="init_boot"
    [4]="init_boot"
    [5]="boot"
    [6]="boot"
)

auto_root_pipeline() {
    ui_header "光之觉醒 · ROOT 仪式"

    cached_network_check
    [ $NET_STATUS -ne 0 ] && { ui_error "$MSG_NETWORK_DOWN"; ui_pause; return; }
    adb devices 2>/dev/null | grep -v "List" | grep -q "device" || { ui_error "无法感知设备存在"; ui_pause; return; }

    # 选择管理器
    echo -e "\n选择光之媒介:"
    echo "  1) KernelSU 官方       2) KernelSU-Next"
    echo "  3) SukiSU-Ultra        4) ReSukiSU (每日)"
    echo "  5) FolkPatch           6) APatch 官方"
    read -p "选择 [1-6]: " mc

    local recommended_part="${MANAGER_PARTITION[$mc]:-}"
    if [ -z "$recommended_part" ]; then
        ui_error "$MSG_INVALID_CHOICE"
        ui_pause
        return
    fi

    # 选择镜像来源模式
    echo ""
    echo -e "${COLOR_HIGHLIGHT}选择镜像来源:${COLOR_RESET}"
    echo -e "  ${COLOR_PRIMARY}1)${COLOR_RESET} 自动匹配 — 使用推荐分区 ${COLOR_ACCENT}${recommended_part}${COLOR_RESET} (${recommended_part}.img)"
    echo -e "  ${COLOR_PRIMARY}2)${COLOR_RESET} 自定义路径 — 手动指定分区和镜像文件"
    read -p "选择 [1-2]: " mode_choice

    local target_img part_name

    case $mode_choice in
        1)
            # 模式一：自动匹配
            target_img="${recommended_part}.img"
            part_name="$recommended_part"
            echo -e "\n${COLOR_ACCENT}使用推荐分区:${COLOR_RESET} ${COLOR_PRIMARY}${part_name}${COLOR_RESET} (${target_img})"

            [ ! -f "${OFFICIAL_PATH}${target_img}" ] && {
                ui_error "找不到 ${target_img}"
                ui_warn "请将官方固件的 ${target_img} 放入 ${OFFICIAL_PATH}"
                ui_warn "或选择模式二，手动指定镜像文件路径"
                ui_pause
                return
            }
            ;;

        2)
            # 模式二：自定义路径
            echo ""
            echo -e "${COLOR_WARN}请选择要刷入的分区类型:${COLOR_RESET}"
            echo "  1) boot"
            echo "  2) init_boot"
            read -p "选择 [1-2]: " part_choice
            case $part_choice in
                1) part_name="boot" ;;
                2) part_name="init_boot" ;;
                *) ui_error "$MSG_INVALID_CHOICE"; ui_pause; return ;;
            esac

            echo ""
            read -p "请输入 ${part_name}.img 的完整路径: " custom_path
            custom_path=$(sanitize_path "$custom_path") || { ui_pause; return; }
            [ ! -f "$custom_path" ] && { ui_error "文件不存在: $custom_path"; ui_pause; return; }

            target_img="$custom_path"
            echo -e "\n${COLOR_ACCENT}使用自定义镜像:${COLOR_RESET} ${COLOR_PRIMARY}${target_img}${COLOR_RESET}"
            ;;

        *)
            ui_error "$MSG_INVALID_CHOICE"
            ui_pause
            return
            ;;
    esac

    # 下载管理器 APK
    local apk=""
    case $mc in
        1) apk=$(fetch_and_verify_apk "tiann/KernelSU" "KSU" "false") ;;
        2) apk=$(fetch_and_verify_apk "KernelSU-Next/KernelSU-Next" "KSU-Next" "false") ;;
        3) apk=$(fetch_and_verify_apk "SukiSU-Ultra/SukiSU-Ultra" "SukiSU" "false") ;;
        4) apk=$(fetch_and_verify_apk "https://nightly.link/ReSukiSU/ReSukiSU/workflows/build-manager/main/Manager-release.zip" "ReSukiSU" "true") ;;
        5) apk=$(fetch_and_verify_apk "LyraVoid/FolkPatch" "FolkPatch" "false") ;;
        6) apk=$(fetch_and_verify_apk "bmax121/APatch" "APatch" "false") ;;
    esac

    [ ! -f "$apk" ] && { ui_error "光之媒介未能降临"; ui_pause; return; }

    run_step "1/4" "安置光之媒介" adb install -r "$apk" || { ui_pause; return; }

    # 传递镜像到手机
    if [ "$mode_choice" = "1" ]; then
        run_step "2/4" "传递原始光芒" adb push "${OFFICIAL_PATH}${target_img}" /sdcard/Download/ || { ui_pause; return; }
    else
        run_step "2/4" "传递原始光芒" adb push "$target_img" /sdcard/Download/ || { ui_pause; return; }
    fi

    echo -e "\n${COLOR_HIGHLIGHT}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${COLOR_RESET}"
    echo -e "${COLOR_WARN} 请在管理器中修补 /sdcard/Download/ 里的镜像文件${COLOR_RESET}"
    echo -e "${COLOR_HIGHLIGHT}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${COLOR_RESET}"
    for ((i=180; i>0; i--)); do
        printf "\r⏰ 吟唱剩余 %3d 秒 [按任意键继续]... " $i
        read -s -n1 -t1 && break
    done
    echo ""

    local rmt
    rmt=$(adb shell "ls -t /sdcard/Download/*patched*.img 2>/dev/null" | head -1 | tr -d '\r\n')
    [ -z "$rmt" ] && { ui_error "未找到修补后的光芒！"; ui_pause; return; }

    local local_save="${ROOT_PATH}patched_ready.img"
    run_step "3/4" "回收光芒" adb pull "$rmt" "$local_save" || { ui_pause; return; }
    run_step "3/4" "固化权限" chown "$REAL_USER:$REAL_USER" "$local_save" || { ui_pause; return; }

    run_step "4/4" "进入变身姿态" adb reboot bootloader || { ui_pause; return; }
    local fb=0
    for ((j=0; j<30; j++)); do
        fastboot devices 2>/dev/null | grep -q "fastboot" && { fb=1; break; }
        sleep 1
    done
    [ $fb -eq 0 ] && { ui_error "无法进入变身姿态"; ui_pause; return; }

    verify_bl_unlocked || return

    echo -e "\n${COLOR_HIGHLIGHT}注入方式:${COLOR_RESET} 1) 试探注入  2) 永久烙印"
    read -p "选择 [1-2]: " sc
    case $sc in
        1)
            confirm_destructive "试探注入: fastboot boot $local_save" || { sleep 1; return; }
            run_step "注入" "试探启动" fastboot boot "$local_save"
            [ $? -eq 0 ] && { ui_success "试探注入成功！"; sleep 2; } || { ui_error "注入失败..."; ui_pause; }
            ;;
        2)
            confirm_destructive "永久烙印: fastboot flash ${part_name}" || { sleep 1; return; }
            run_step "烙印" "写入 ${part_name}" fastboot flash "${part_name}" "$local_save" || { ui_pause; return; }
            run_step "烙印" "重启设备" fastboot reboot || { ui_pause; return; }
            ui_success "烙印完成！"
            sleep 2
            ;;
        *) ui_error "$MSG_INVALID_CHOICE"; sleep 1 ;;
    esac
}