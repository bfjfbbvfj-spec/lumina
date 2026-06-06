#!/bin/bash
# lib/download.sh - Lumina 下载模块 v5.3 

declare -gA APK_SHA256=(
    ["KernelSU"]=""
    ["KernelSU-Next"]=""
    ["APatch"]=""
)

verify_sha256() {
    local file="$1" expected="$2" actual
    if [ -z "$expected" ]; then
        echo -e "\e[1;33m◈ 未提供 ${file} 的 SHA-256 哈希值。\e[0m" >&2
        echo -e "\e[1;33m◈ 该文件无法验证完整性，使用风险自负。\e[0m" >&2
        read -p "是否继续？[y/N]: " cfm
        [[ "$cfm" =~ ^[Yy]$ ]] && return 0
        return 1
    fi
    actual=$(sha256sum "$file" | cut -d' ' -f1)
    [ "$actual" = "$expected" ] && return 0
    echo -e "\e[1;31m✧ SHA-256 校验失败！文件可能被篡改或损坏\e[0m" >&2
    rm -f "$file"
    return 1
}

safe_unzip() {
    local zip_file="$1" dest_dir="$2" file resolved filelist
    mkdir -p "$dest_dir"
    filelist=$(unzip -Z1 "$zip_file" 2>/dev/null) || { echo -e "\e[1;31m✧ 无法读取 ZIP 文件列表\e[0m" >&2; return 1; }
    while IFS= read -r file; do
        [ -z "$file" ] && continue
        resolved="$(realpath -m "${dest_dir}/${file}" 2>/dev/null)" || { echo -e "\e[1;31m✧ 无法解析路径\e[0m" >&2; return 1; }
        [[ "$resolved" == "$dest_dir" || "$resolved" == "${dest_dir}/"* ]] || { echo -e "\e[1;31m✧ Zip Slip 检测\e[0m" >&2; return 1; }
    done <<< "$filelist"
    unzip -qo "$zip_file" -d "$dest_dir" 2>/dev/null || { echo -e "\e[1;31m✧ 解压失败\e[0m" >&2; return 1; }
}

fetch_and_verify_apk() {
    local repo_path=$1 display_name=$2 is_nightly=$3 tmp_json dl_url file_name ver_tag="最新" final_apk
    mkdir -p "$APK_FOLDER"
    chown -R "$REAL_USER:$REAL_USER" "$APK_FOLDER" 2>/dev/null || true

    if [ "$is_nightly" = "true" ]; then
        dl_url="$repo_path"
        file_name="Manager-release.zip"
        ver_tag="夜辉版"
    else
        tmp_json="${APK_FOLDER}/release_info.json"
        curl -sS --connect-timeout 8 "https://api.github.com/repos/${repo_path}/releases/latest" -o "$tmp_json" 2>/dev/null
        [ $? -ne 0 ] || [ ! -s "$tmp_json" ] && { echo -e "\e[1;31m✧ 星辉回应中断\e[0m" >&2; rm -f "$tmp_json"; return 1; }
        ver_tag=$(jq -r '.tag_name' "$tmp_json" 2>/dev/null)
        [ -z "$ver_tag" ] || [ "$ver_tag" = "null" ] && { echo -e "\e[1;31m✧ 无法解读星辉\e[0m" >&2; rm -f "$tmp_json"; return 1; }
        dl_url=$(jq -r '.assets[]? | .browser_download_url' "$tmp_json" 2>/dev/null | grep -iE '\.(apk|zip)$' | head -1)
        [ -z "$dl_url" ] && dl_url=$(jq -r '.assets[]? | .browser_download_url' "$tmp_json" 2>/dev/null | head -1)
        file_name=$(basename "$dl_url" 2>/dev/null)
        rm -f "$tmp_json"
    fi

    [ -z "$dl_url" ] || [ "$dl_url" = "null" ] && { echo -e "\e[1;31m✧ 星辉中未找到此物\e[0m" >&2; return 1; }

    echo -e "\e[1;36m  光之造物: \e[1;35m${display_name}\e[0m  版本: \e[1;33m${ver_tag}\e[0m" >&2
    echo -e "\e[1;33m◈ 要接引这道星辉吗？\e[0m" >&2
    read -p " [y/n]: " v
    [[ ! "$v" =~ ^[Yy]$ ]] && { echo -e "\e[1;31m✧ 星辉被婉拒\e[0m" >&2; return 2; }

    local local_file="${APK_FOLDER}/${file_name}"
    curl -f -L -# -o "$local_file" "$dl_url" 2>/dev/null
    [ $? -ne 0 ] || [ ! -s "$local_file" ] && { echo -e "\e[1;31m✧ 星辉坠落或为空\e[0m" >&2; rm -f "$local_file"; return 1; }

    local expected_hash="${APK_SHA256[$display_name]:-}"
    verify_sha256 "$local_file" "$expected_hash" || return 1

    final_apk="$local_file"
    if [[ "$file_name" == *.zip ]]; then
        local tmpd="${APK_FOLDER}/extracted_tmp/"
        mkdir -p "$tmpd"
        safe_unzip "$local_file" "$tmpd" || { rm -rf "$tmpd"; return 1; }
        local found; found=$(ls "${tmpd}"*.apk 2>/dev/null | head -1)
        if [ -n "$found" ]; then
            final_apk="${APK_FOLDER}/${display_name}_extracted.apk"
            mv "$found" "$final_apk"
        else
            echo -e "\e[1;31m✧ 包裹中空无一物\e[0m" >&2
            rm -rf "$tmpd"
            return 1
        fi
        rm -rf "$tmpd"
    fi

    chown "$REAL_USER:$REAL_USER" "$final_apk" 2>/dev/null || true
    printf "%s" "$final_apk"
}