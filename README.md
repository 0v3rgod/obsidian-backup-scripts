# Obsidian Backup (Arch -> Umbrel)

Backup do vault Obsidian do **Arch** para o **Umbrel** via `rsync` + `ssh`
(Tailscale ou LAN). Substitui o esquema antigo que apontava para o Termux do
celular.

## O que faz

- `push`: espelha o vault local no Umbrel (`/home/umbrel/spook-backups/obsidian-vault`)
- `pull`: restaura do Umbrel para o Arch (pede confirmacao; use `--yes` para automacao)
- `--dry-run`: mostra o que seria transferido sem alterar nada
- Guarda contra vault vazio (`OBSIDIAN_MIN_FILES`, default 5), lock contra execucao simultanea e checagem de SSH/rsync

## Requisitos

- `rsync` e `ssh` no Arch
- alias SSH `umbrel` no `~/.ssh/config` (o mesmo que os outros backups usam)
- `rsync` instalado no Umbrel
- vault local (default: `~/OBSIDIAN/obsidian`)

## Instalar

```bash
git clone https://github.com/0v3rgod/obsidian-backup-scripts.git
cd obsidian-backup-scripts
./install.sh
```

O `install.sh` copia o script para `~/.local/bin`, instala o service/timer de
usuario e ativa o timer diario (03:00, com atraso aleatorio de ate 15 min).

## Uso manual

```bash
# Teste sem alterar o destino
obsidian-backup.sh push --dry-run

# Backup real
obsidian-backup.sh push

# Restaurar do Umbrel (sobrescreve o vault local)
obsidian-backup.sh pull
```

## Variaveis

| Variavel | Default | Descricao |
|----------|---------|-----------|
| `OBSIDIAN_VAULT` | `$HOME/OBSIDIAN/obsidian` | vault local |
| `OBSIDIAN_REMOTE` | `umbrel` | host SSH do destino |
| `OBSIDIAN_REMOTE_DIR` | `/home/umbrel/spook-backups/obsidian-vault` | pasta no Umbrel |
| `OBSIDIAN_MIN_FILES` | `5` | minimo de `.md`/`.canvas` para permitir o push |

Exemplo:

```bash
OBSIDIAN_REMOTE_DIR=/home/umbrel/meu-vault obsidian-backup.sh push
```

## systemd

```bash
systemctl --user status obsidian-backup.timer
systemctl --user start obsidian-backup.service   # roda agora
journalctl --user -u obsidian-backup.service -f
```

O service chama `%h/.local/bin/obsidian-backup.sh push`; o timer roda todo dia
as 03:00 (`Persistent=true`, entao recupera se o PC estava desligado).

## Restaurar

```bash
obsidian-backup.sh pull
# ou, sem interacao:
obsidian-backup.sh pull --yes
```

O `pull` usa `--delete`: o conteudo local fica igual ao do Umbrel. Feche o
Obsidian antes de restaurar.

## Seguranca

- Nao guarda senha nem token: usa a chave SSH ja configurada para o Umbrel.
- Nao versiona o vault; o repo contem apenas os scripts.
- O `--delete` e protegido pelo minimo de arquivos e pelos excludes
  (`.obsidian/workspace*`, `.trash/`, `.DS_Store`, `Thumbs.db`).

## Licenca

MIT
