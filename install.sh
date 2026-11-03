#!/usr/bin/env bash
# Instala o backup como user systemd timer
set -euo pipefail

INSTALL_DIR="$HOME/.local/bin"
mkdir -p "$INSTALL_DIR"

cp obsidian-backup.sh "$INSTALL_DIR/"
chmod +x "$INSTALL_DIR/obsidian-backup.sh"

mkdir -p "$HOME/.config/systemd/user"
cp obsidian-backup.service obsidian-backup.timer "$HOME/.config/systemd/user/"

systemctl --user daemon-reload
systemctl --user enable --now obsidian-backup.timer

log "Backup instalado. Verifique com: systemctl --user status obsidian-backup.timer"
