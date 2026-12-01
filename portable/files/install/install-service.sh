#!/usr/bin/env bash
# Makes SpecForge a system service (systemd): it starts when the box starts, and restarts if it stops.
# Run as root, from the SpecForge folder:  sudo install/install-service.sh
# It runs SpecForge as the user "specforge" (created if needed), from this folder. Undo it with
#   sudo systemctl disable --now specforge && sudo rm /etc/systemd/system/specforge.service
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Run this as root: sudo $0" >&2; exit 1; }
command -v systemctl >/dev/null || { echo "This box has no systemd: start SpecForge with bin/specforge start instead." >&2; exit 1; }
home="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
user="${SPECFORGE_USER:-specforge}"

if ! id "$user" >/dev/null 2>&1; then
  useradd --system --no-create-home --home-dir "$home" --shell /usr/sbin/nologin "$user" 2>/dev/null \
    || useradd -r -M -d "$home" -s /sbin/nologin "$user"
  echo "Created the user $user."
fi
mkdir -p "$home/data" "$home/logs" "$home/run" "$home/.npm" "$home/app"
chown -R "$user" "$home/data" "$home/logs" "$home/run" "$home/.npm" "$home/app"

cat > /etc/systemd/system/specforge.service <<UNIT
[Unit]
Description=SpecForge
After=network-online.target
Wants=network-online.target

[Service]
User=$user
WorkingDirectory=$home
Environment=SPECFORGE_HOME=$home
ExecStart=$home/bin/specforge run
SuccessExitStatus=143
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable --now specforge
echo "SpecForge is now a service: systemctl status specforge; journalctl -u specforge -f"
echo "Its settings are in $home/conf/specforge.yml (then: systemctl restart specforge)."
if command -v firewall-cmd >/dev/null && firewall-cmd --state >/dev/null 2>&1; then
  echo "This box runs firewalld: to let other computers in, run: firewall-cmd --permanent --add-port=8080/tcp && firewall-cmd --reload"
elif command -v ufw >/dev/null && ufw status 2>/dev/null | grep -q active; then
  echo "This box runs ufw: to let other computers in, run: ufw allow 8080/tcp"
fi
