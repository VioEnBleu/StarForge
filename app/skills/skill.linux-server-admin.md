---
name: linux-server-admin
description: Administer Linux servers - users, SSH hardening, firewall, systemd services, packages, disk/memory troubleshooting, logs, updates, backups. Use for VPS, homelab and game-server hosts.
license: MIT
---
# Linux server admin

## First setup
- Create a sudo user, SSH key login only (`PasswordAuthentication no`, `PermitRootLogin no`), keep a second session open while changing SSH config.
- Firewall: `ufw default deny incoming; ufw allow OpenSSH; ufw allow 80,443/tcp; ufw enable` (add game ports explicitly, e.g. 25565/tcp).
- Automatic security updates (`unattended-upgrades` on Debian/Ubuntu), fail2ban or CrowdSec for SSH.
- Time sync + correct timezone; hostname set.

## Services
- systemd unit per app: `User=`, `WorkingDirectory=`, `ExecStart=`, `Restart=on-failure`, `EnvironmentFile=`. `systemctl enable --now app`, logs `journalctl -u app -f`.
- Minecraft/game servers: run as a dedicated user, in `tmux`/`screen` or systemd with a console helper (or a panel), Aikar's flags for Java, backups before updates.

## Troubleshooting toolkit
- CPU/mem: `htop`, `free -h`, `ps aux --sort=-%mem | head`.
- Disk: `df -h`, `du -sh * | sort -h`, `ncdu`. Inodes: `df -i`.
- Network/ports: `ss -tulpn`, `curl -v`, `dig`, `mtr`.
- Logs: `journalctl -p err -b`, `/var/log/`, `dmesg -T` (OOM kills!).
- Permissions: `ls -la`, `namei -l /path`, check user/group of the service.

## Backups
3-2-1 rule; automate (restic/borg) with retention; DB dumps (not raw files of a running DB); test restores.

## Safety
Read commands before running with sudo; `rm -rf` with absolute, double-checked paths; snapshot/backup before upgrades.
