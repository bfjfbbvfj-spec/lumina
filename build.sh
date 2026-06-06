#!/bin/bash
# Lumina 打包脚本 v5.2
# 依赖: makeself
# 输出: lumina-v5.2.run

set -e

VERSION="${1:-5.2}"
OUTPUT="lumina-v${VERSION}.run"

echo "✦ Lumina 打包中 v${VERSION} ✦"

command -v makeself &>/dev/null || {
    echo "✧ 请安装 makeself: sudo dnf install -y makeself"
    exit 1
}

for f in lumina.sh \
         lib/ui.sh lib/safety.sh lib/flash.sh lib/backup.sh \
         lib/download.sh lib/root.sh lib/logger.sh \
         data/device.conf installer.sh; do
    [ -f "$f" ] || { echo "✧ 缺少文件: $f"; exit 1; }
done

chmod +x lumina.sh lib/*.sh data/*.conf installer.sh build.sh 2>/dev/null || true
rm -f "$OUTPUT"

makeself --notemp --nox11 "$(pwd)" "$OUTPUT" "✦ Lumina 光之魔法终端 v${VERSION}" ./installer.sh

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✦ 打包完成: ${OUTPUT}"
echo "  用户安装: ./${OUTPUT}"
echo "  启动: sudo lumina"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"