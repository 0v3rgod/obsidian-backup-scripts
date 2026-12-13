#!/usr/bin/env bash
# Instala o backup do vault Obsidian como timer de usuario do systemd.
set -euo pipefail

log() { echo "[obsidian-backup] $*"; }

BIN_DIR="${XDG_BIN_HOME:-$HOME/.local/bin}"
UNIT_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"

mkdir -p "$BIN_DIR" "$UNIT_DIR"
install -m 0755 obsidian-backup.sh "$BIN_DIR/obsidian-backup.sh"
install -m 0644 obsidian-backup.service obsidian-backup.timer "$UNIT_DIR/"

systemctl --user daemon-reload
systemctl --user enable --now obsidian-backup.timer

log "instalado em $BIN_DIR/obsidian-backup.sh"
log "teste: $BIN_DIR/obsidian-backup.sh push --dry-run"
log "status: systemctl --user status obsidian-backup.timer"
