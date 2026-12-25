#!/data/data/com.termux/files/usr/bin/env bash

set -euo pipefail

echo "[Chezmoi] termux change repo"
echo "deb https://mirror.sjtu.edu.cn/termux/termux-main/ stable main" > "$PREFIX/etc/apt/sources.list"
