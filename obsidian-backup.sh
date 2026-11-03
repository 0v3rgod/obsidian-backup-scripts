#!/usr/bin/env bash
# Backup do vault Obsidian via rsync + SSH (Tailscale)
# Uso: ./obsidian-backup.sh [push|pull]
#
# push: Arch -> Android (via Termux no Poco X7)
# pull: Android -> Arch

set -euo pipefail

VAULT_LOCAL="$HOME/obsidian-vault"
VAULT_REMOTO="/data/data/com.termux/files/home/obsidian-vault"
HOST_REMOTO="poco-x7"  # alias no ~/.ssh/config (Tailscale IP do celular)
USUARIO_REMOTO="u0_aXXX"  # usuário Termux (ver com `whoami` no Termux)

# Cores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() { echo -e "${GREEN}[BACKUP]${NC} $*"; }
warn() { echo -e "${YELLOW}[AVISO]${NC} $*"; }
err() { echo -e "${RED}[ERRO]${NC} $*"; }

# Verifica conexão Tailscale
check_tailscale() {
    if ! tailscale status --peers | grep -q "$HOST_REMOTO"; then
        err "Dispositivo $HOST_REMOTO não encontrado no Tailscale"
        return 1
    fi
    log "Tailscale OK: $HOST_REMOTO online"
}

push() {
    log "Push: $VAULT_LOCAL -> $HOST_REMOTO:$VAULT_REMOTO"
    check_tailscale || return 1
    rsync -avz --delete --progress \
        --exclude='.obsidian/workspace*' \
        --exclude='.trash/' \
        "$VAULT_LOCAL/" "$USUARIO_REMOTO@$HOST_REMOTO:$VAULT_REMOTO/"
    log "Push concluído"
}

pull() {
    log "Pull: $HOST_REMOTO:$VAULT_REMOTO -> $VAULT_LOCAL"
    check_tailscale || return 1
    rsync -avz --delete --progress \
        --exclude='.obsidian/workspace*' \
        --exclude='.trash/' \
        "$USUARIO_REMOTO@$HOST_REMOTO:$VAULT_REMOTO/" "$VAULT_LOCAL/"
    log "Pull concluído"
}

case "${1:-}" in
    push) push ;;
    pull) pull ;;
    *) echo "Uso: $0 [push|pull]"; exit 1 ;;
esac
