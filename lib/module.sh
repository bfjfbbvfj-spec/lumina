#!/bin/bash
# lib/module.sh - Lumina 模块下载 v2.2 (Final)

readonly MODULE_ORDER=("YuriKey" "ZygiskNext" "PlayIntegrityFork" "TrickyStore" "Vector")

declare -gA PRESET_MODULES=(
    ["YuriKey"]="Yurii0307/yurikey"
    ["ZygiskNext"]="Dr-TSNG/ZygiskNext"
    ["PlayIntegrityFork"]="osm0sis/PlayIntegrityFork"
    ["TrickyStore"]="5ec1cff/TrickyStore"
    ["Vector"]="JingMatrix/Vector"
)

install_module() {
    ui_header "光之共鸣 · 模块下载"

    adb devices 2>/dev/null | grep -v "List" | grep -q "device" || {
        ui_error "无法感知设备存在"
        ui_pause
        return
    }

    while true; do
        clear
        ui_header "光之共鸣 · 预设模块"
        echo -e " 以下是你常用的模块列表，Lumina 将自动获取最新版本："
        echo ""
        
        local idx=1
        for name in "${MODULE_ORDER[@]}"; do
            echo -e " ${COLOR_PRIMARY}${idx}.${COLOR_RESET} ${COLOR_ACCENT}${name}${COLOR_RESET}"
            idx=$((idx+1))
        done
        
        echo ""
        echo -e " ${COLOR_PRIMARY}0.${COLOR_RESET} 返回主菜单"
        ui_separator
        read -p "选择要下载的模块 [0-${#MODULE_ORDER[@]}]: " mod_choice
        
        case $mod_choice in
            0) return ;;
            *)
                if [ "$mod_choice" -ge 1 ] 2>/dev/null && [ "$mod_choice" -le "${#MODULE_ORDER[@]}" ]; then
                    local selected_name="${MODULE_ORDER[$((mod_choice-1))]}"
                    local selected_repo="${PRESET_MODULES[$selected_name]}"
                    download_module_from_github "$selected_name" "$selected_repo"
                else
                    ui_error "$MSG_INVALID_CHOICE"
                    sleep 1
                fi
                ;;
        esac
    done
}

download_module_from_github() {
    local display_name="$1" repo_path="$2"
    local tmp_json="${APK_FOLDER}/module_release_$$.json" dl_url="" file_name=""

    echo ""
    echo -e " ${COLOR_DANGER}⚠️  警告：此模块未经 SHA-256 哈希校验，请确保来源可信！${COLOR_RESET}"
    echo ""
    
    ui_warn "正在获取 [${display_name}] 的最新版本..."

    run_step "星辉" "查询 ${display_name} 最新版本" \
        curl -f -sS --connect-timeout 8 "https://api.github.com/repos/${repo_path}/releases/latest" -o "$tmp_json" \
        || { ui_error "获取版本信息失败 (HTTP 错误或网络问题)"; rm -f "$tmp_json"; ui_pause; return; }

    local ver_tag
    ver_tag=$(jq -r '.tag_name' "$tmp_json" 2>/dev/null)
    if [ -z "$ver_tag" ] || [ "$ver_tag" = "null" ]; then
        ui_error "无法解析版本信息"
        rm -f "$tmp_json"
        ui_pause
        return
    fi

    dl_url=$(jq -r '.assets[]? | .browser_download_url' "$tmp_json" | grep -i '\.zip$' | head -1)
    if [ -z "$dl_url" ]; then
        dl_url=$(jq -r '.assets[]? | .browser_download_url' "$tmp_json" | head -1)
    fi

    file_name=$(basename "$dl_url" 2>/dev/null)
    [ -z "$file_name" ] && file_name="${display_name}_${ver_tag}.zip"

    rm -f "$tmp_json"

    if [ -z "$dl_url" ] || [ "$dl_url" = "null" ]; then
        ui_error "未找到可下载的文件"
        ui_pause
        return
    fi

    echo ""
    echo -e " ${COLOR_ACCENT}模块名称:${COLOR_RESET} ${COLOR_PRIMARY}${display_name}${COLOR_RESET}"
    echo -e " ${COLOR_ACCENT}最新版本:${COLOR_RESET} ${COLOR_WARN}${ver_tag}${COLOR_RESET}"
    echo -e " ${COLOR_ACCENT}文件名:${COLOR_RESET} ${file_name}"
    echo ""

    read -p "确认下载？[Y/n]: " cfm
    [[ "$cfm" = "n" || "$cfm" = "N" ]] && { ui_warn "已取消"; return; }

    local local_zip="${APK_FOLDER}/module_${display_name}_$$.zip"
    
    run_step "下载" "获取 ${display_name}" \
        curl -f -L -# -o "$local_zip" "$dl_url" \
        || { ui_error "下载失败"; rm -f "$local_zip"; ui_pause; return; }

    if [ ! -s "$local_zip" ]; then
        ui_error "下载的文件为空"
        rm -f "$local_zip"
        ui_pause
        return
    fi

    local device_path="/sdcard/Download/${display_name}.zip"
    ui_warn "正在推送到手机 Download 目录..."
    
    run_step "推送" "上传 ${display_name} 到手机" \
        adb push "$local_zip" "$device_path" \
        || { ui_error "推送失败，请检查 USB 连接"; rm -f "$local_zip"; ui_pause; return; }

    rm -f "$local_zip"

    ui_success "[${display_name}] 已推送至手机 Download 目录！"
    echo -e " ${COLOR_WARN}请打开管理器 App → 模块 → 从本地安装 → 选择 ${display_name}.zip${COLOR_RESET}"
    echo ""
    ui_pause
}