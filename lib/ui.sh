#!/bin/bash
# lib/ui.sh - Lumina UI 层 v5.3

PINK='\e[1;35m'
MINT='\e[1;36m'
SOFT_YELLOW='\e[1;33m'
DREAMY_PURPLE='\e[1;35m'
CRASH='\e[1;31m'
NC='\e[0m'

COLOR_PRIMARY="$PINK"
COLOR_ACCENT="$MINT"
COLOR_WARN="$SOFT_YELLOW"
COLOR_HIGHLIGHT="$DREAMY_PURPLE"
COLOR_DANGER="$CRASH"
COLOR_RESET="$NC"

MSG_NO_ROOT="光之力需要管理员权限才能展开结界，请用 sudo 重新召唤 Lumina 吧。"
MSG_GOODBYE="光芒消散... 要再次召唤我哦。Lumina 永远在这里等你 ✨"
MSG_INVALID_CHOICE="这片光芒无法响应你的请求..."
MSG_OPERATION_CANCELLED="光芒收回，什么也没有发生。"
MSG_CHECKING_DEVICES="感知周围的设备气息..."
MSG_NO_9008="未感应到沉睡中的设备..."
MSG_MISSING_FILE="光芒找不到所需的文件..."
MSG_FILE_NOT_FOUND="文件不在此处，光芒无法触及。"
MSG_NETWORK_DOWN="星辉网络连接中断..."

log() { 
    local target_log="${LOG_FILE:-/dev/null}"
    echo -e "$1" | tee -a "$target_log" >&2
}

ui_banner() {
    log "${COLOR_PRIMARY}
         ✦  ·  ✦  ·  ✦
      ✦                    ✦
   ·     ✨  L U M I N A  ✨     ·
  ✦        光 之 魔 法 阵        ✦
   ·       ◇  终  端  ◇       ·
      ✦                    ✦
         ✦  ·  ✦  ·  ✦
${COLOR_RESET}"
}

ui_separator()      { log "${COLOR_PRIMARY}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${COLOR_RESET}"; }
ui_success()        { log "${COLOR_PRIMARY}✦ $1${COLOR_RESET}"; }
ui_warn()           { log "${COLOR_WARN}◈ $1${COLOR_RESET}"; }
ui_error()          { log "${COLOR_DANGER}✧ [结界波动] $1${COLOR_RESET}"; }
ui_fatal()          { log "${COLOR_DANGER}✧ [结界崩坏] $1${COLOR_RESET}"; exit 1; }
ui_status_ready()   { echo -e "${COLOR_PRIMARY}✦ 就绪${COLOR_RESET}"; }
ui_status_missing() { echo -e "${COLOR_DANGER}✧ 缺失${COLOR_RESET}"; }
ui_status_net_ok()  { echo -e "${COLOR_PRIMARY}✦ 星辉在线${COLOR_RESET}"; }
ui_status_net_down(){ echo -e "${COLOR_DANGER}✧ 星辉离线${COLOR_RESET}"; }

ui_header() {
    log "${COLOR_HIGHLIGHT}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${COLOR_RESET}"
    log "${COLOR_ACCENT}       $1${COLOR_RESET}"
    log "${COLOR_HIGHLIGHT}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${COLOR_RESET}"
}

ui_pause() { read -p "按 [回车键] 继续吟唱..."; }

run_step() {
    local step_label="$1" description="$2"; shift 2
    echo ""
    log "${COLOR_HIGHLIGHT}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${COLOR_RESET}"
    log "${COLOR_ACCENT}[${step_label}] ${description}${COLOR_RESET}"
    log "${COLOR_WARN}  ▶ 执行指令: $*${COLOR_RESET}"
    log "${COLOR_HIGHLIGHT}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${COLOR_RESET}"

    local safe_cmd
    safe_cmd=$(printf "%q " "$@")
    
    local ret=0
    eval "$safe_cmd" || ret=$?

    if [ $ret -eq 0 ]; then
        log "${COLOR_PRIMARY}  ✔ [${step_label}] 完成 ✨${COLOR_RESET}"
    else
        log "${COLOR_DANGER}  ✘ [${step_label}] 失败 (退出码: ${ret})${COLOR_RESET}"
    fi

    return $ret
}