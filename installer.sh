#!/bin/bash
# Lumina 安装器 v5.2

INSTALL_DIR="${HOME}/.lumina"
BIN_DIR="${HOME}/.local/bin"
BIN_LINK="${BIN_DIR}/lumina"

echo "✦ Lumina 光之魔法阵 · 安装中 ✦"
echo ""

mkdir -p "$INSTALL_DIR/lib" "$INSTALL_DIR/data" "$INSTALL_DIR/logs" || {
    echo "✧ 无法创建安装目录"
    exit 1
}
mkdir -p "$BIN_DIR"

cp -f lumina.sh "$INSTALL_DIR/"
cp -f lib/*.sh "$INSTALL_DIR/lib/"
cp -f data/*.conf "$INSTALL_DIR/data/"

chmod +x "$INSTALL_DIR/lumina.sh"
chmod +x "$INSTALL_DIR/lib/"*.sh
chmod +x "$INSTALL_DIR/data/"*.conf

source "${INSTALL_DIR}/lib/safety.sh"
SCRIPT_DIR="$INSTALL_DIR" harden_permissions "$INSTALL_DIR"

ln -sf "$INSTALL_DIR/lumina.sh" "$BIN_LINK"

echo "$PATH" | grep -q "$BIN_DIR" || {
    echo ""
    echo -e "\e[1;33m◈ 注意: ~/.local/bin 不在 PATH 中\e[0m"
    echo "  请将以下行加入 ~/.bashrc (或 ~/.zshrc) 后重新打开终端:"
    echo -e "  \e[1;35mexport PATH=\"\$HOME/.local/bin:\$PATH\"\e[0m"
}

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✦ Lumina 安装完成！"
echo "  启动: sudo lumina"
echo "  (或: sudo ~/.local/bin/lumina)"
echo "  指定配置: sudo lumina /path/to/device.conf"
echo "  日志: ~/.lumina/logs/"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"