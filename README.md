# Obsidian Backup Scripts

Backup automatizado do vault Obsidian entre Arch (notebook) e Android (Poco X7 via Termux + Tailscale).

## Componentes

| Arquivo | Descrição |
|---------|-----------|
| `obsidian-backup.sh` | Script principal (push/pull via rsync + SSH) |
| `obsidian-backup.service` | Systemd user service (oneshot) |
| `obsidian-backup.timer` | Systemd timer (diário às 03:00) |
| `install.sh` | Instala no `~/.local/bin` e ativa o timer |

## Pré-requisitos

1. **Termux no celular** com `openssh` e `rsync` instalados:
   ```bash
   pkg install openssh rsync
   ssh-keygen -t ed25519
   # Copie a chave pública para o Arch: ssh-copy-id u0_aXXX@100.x.x.x
   ```
2. **Tailscale** ativo em ambos (o celular fica acessível via IP 100.x.x.x)
3. **Alias SSH** no `~/.ssh/config` do Arch:
   ```
   Host poco-x7
       HostName 100.66.95.80
       User u0_aXXX
       IdentityFile ~/.ssh/id_ed25519
   ```
4. Vault Obsidian em `~/obsidian-vault` (Arch) e `~/obsidian-vault` (Termux)

## Instalação

```bash
./install.sh
```

## Uso manual

```bash
# Arch -> Celular
obsidian-backup.sh push

# Celular -> Arch
obsidian-backup.sh pull
```

## Status

```bash
systemctl --user status obsidian-backup.timer
journalctl --user -u obsidian-backup.service -f
```

## Licença

MIT
