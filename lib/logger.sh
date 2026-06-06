#!/bin/bash
# lib/logger.sh - Lumina 日志模块 v5.2

LOG_DIR="${SCRIPT_DIR}/logs"
LOG_FILE="${LOG_DIR}/lumina_$(date +%Y%m%d_%H%M%S).log"

init_logger() {
    mkdir -p "$LOG_DIR"
    chmod 700 "$LOG_DIR"

    shopt -s nullglob
    local old_logs=("$LOG_DIR"/lumina_*.log)
    if [ ${#old_logs[@]} -gt 30 ]; then
        ls -t "${old_logs[@]}" | tail -n +31 | xargs rm -f 2>/dev/null || true
    fi
    shopt -u nullglob

    {
        echo "✦ Lumina 日志开始 — $(date)"
        echo "  用户: ${SUDO_USER:-${USER:-unknown}}"
        echo "  设备: ${CONFIG[DEVICE_MODEL]:-未知}"
        echo ""
    } >> "$LOG_FILE"
}