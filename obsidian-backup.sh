#!/usr/bin/env bash
# Backup do vault Obsidian: Arch -> Umbrel (rsync + SSH).
#
# Uso:
#   ./obsidian-backup.sh push [--dry-run] [--yes]
#   ./obsidian-backup.sh pull [--dry-run] [--yes]
#
# Variaveis opcionais:
#   OBSIDIAN_VAULT       vault local          (default: $HOME/OBSIDIAN/obsidian)
#   OBSIDIAN_REMOTE      host SSH do Umbrel   (default: umbrel)
#   OBSIDIAN_REMOTE_DIR  destino no Umbrel    (default: /home/umbrel/spook-backups/obsidian-vault)
#   OBSIDIAN_MIN_FILES   minimo de notas      (default: 5, protege contra vault vazio)
#
# O host SSH "umbrel" deve estar no ~/.ssh/config (Tailscale ou LAN) e o
# Umbrel precisa ter rsync instalado. Nenhuma senha/token fica no repo.

set -euo pipefail

VAULT="${OBSIDIAN_VAULT:-$HOME/OBSIDIAN/obsidian}"
REMOTO="${OBSIDIAN_REMOTE:-umbrel}"
DESTINO="${OBSIDIAN_REMOTE_DIR:-/home/umbrel/spook-backups/obsidian-vault}"
MIN_FILES="${OBSIDIAN_MIN_FILES:-5}"

MODO="${1:-push}"
DRY=0
ASSUME_YES=0
shift || true
for arg in "$@"; do
    case "$arg" in
        --dry-run|-n) DRY=1 ;;
        --yes|-y)     ASSUME_YES=1 ;;
        -h|--help)    sed -n '2,20p' "$0"; exit 0 ;;
        *)            echo "Opcao desconhecida: $arg" >&2; exit 2 ;;
    esac
done

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
if [ ! -t 1 ]; then RED=''; GREEN=''; YELLOW=''; NC=''; fi
log()  { echo -e "${GREEN}[obsidian]${NC} $*"; }
warn() { echo -e "${YELLOW}[aviso]${NC} $*"; }
die()  { echo -e "${RED}[erro]${NC} $*" >&2; exit 1; }

case "$MODO" in
    push|pull) ;;
    *) die "uso: $0 [push|pull] [--dry-run] [--yes]" ;;
esac

[ -d "$VAULT" ] || die "vault nao encontrado: $VAULT"
[ -r "$VAULT" ] || die "sem permissao de leitura: $VAULT"

NOTAS=$(find "$VAULT" -type f \( -name '*.md' -o -name '*.canvas' \) | wc -l)
[ "$NOTAS" -ge "$MIN_FILES" ] || die "vault parece vazio ($NOTAS nota(s) < $MIN_FILES); abortando para nao apagar o destino"
[ -d "$VAULT/.obsidian" ] || warn "vault sem .obsidian/ (config do Obsidian nao sera sincronizada)"

# Um backup por vez.
LOCK="${XDG_CACHE_HOME:-$HOME/.cache}/obsidian-backup.lock"
mkdir -p "$(dirname "$LOCK")"
if command -v flock >/dev/null 2>&1; then
    exec 9>"$LOCK"
    flock -n 9 || die "outra execucao em andamento ($LOCK)"
fi

SSH_OPTS=(-o BatchMode=yes -o ConnectTimeout=10 -o ServerAliveInterval=30)
RSYNC_SSH="ssh ${SSH_OPTS[*]}"

log "verificando SSH: $REMOTO"
ssh "${SSH_OPTS[@]}" "$REMOTO" true >/dev/null 2>&1 || die "SSH para '$REMOTO' falhou (Tailscale/rede/chave?)"
ssh "${SSH_OPTS[@]}" "$REMOTO" 'command -v rsync >/dev/null 2>&1' || die "rsync nao encontrado no host '$REMOTO'"

EXCLUDES=(
    --exclude='.obsidian/workspace*'
    --exclude='.trash/'
    --exclude='.DS_Store'
    --exclude='Thumbs.db'
)

RSYNC_ARGS=(-a --delete --partial --human-readable --stats)
[ "$DRY" -eq 1 ] && RSYNC_ARGS+=(--dry-run)

push() {
    log "push: $VAULT/ -> $REMOTO:$DESTINO/ ($NOTAS notas)"
    local rc=0
    rsync "${RSYNC_ARGS[@]}" --mkpath "${EXCLUDES[@]}" \
        -e "$RSYNC_SSH" "$VAULT/" "$REMOTO:$DESTINO/" || rc=$?
    case "$rc" in
        0) log "push concluido" ;;
        24) warn "rsync rc=24: alguns arquivos sumiram durante a copia; o restante foi enviado" ;;
        *) die "rsync falhou (rc=$rc)" ;;
    esac
    if [ "$DRY" -eq 0 ]; then
        local remotos
        remotos=$(ssh "${SSH_OPTS[@]}" "$REMOTO" "find $(printf '%q' "$DESTINO") -type f | wc -l")
        log "arquivos no destino: $remotos"
    fi
}

pull() {
    ssh "${SSH_OPTS[@]}" "$REMOTO" "test -d $(printf '%q' "$DESTINO")" \
        || die "destino nao existe no '$REMOTO': $DESTINO"
    if [ "$ASSUME_YES" -ne 1 ]; then
        printf 'Isso vai sobrescrever %s com o conteudo de %s:%s. Continuar? [s/N] ' \
            "$VAULT" "$REMOTO" "$DESTINO"
        read -r resposta
        case "$resposta" in s|S|y|Y|sim|SIM) ;; *) log "cancelado"; exit 0 ;; esac
    fi
    log "pull: $REMOTO:$DESTINO/ -> $VAULT/"
    local rc=0
    rsync "${RSYNC_ARGS[@]}" "${EXCLUDES[@]}" \
        -e "$RSYNC_SSH" "$REMOTO:$DESTINO/" "$VAULT/" || rc=$?
    case "$rc" in
        0) log "pull concluido" ;;
        24) warn "rsync rc=24: alguns arquivos sumiram durante a copia; o restante foi restaurado" ;;
        *) die "rsync falhou (rc=$rc)" ;;
    esac
}

if [ "$MODO" = "push" ]; then push; else pull; fi
