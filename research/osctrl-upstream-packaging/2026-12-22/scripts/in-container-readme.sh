#!/bin/bash
# Throwaway archlinux systemd container, osctrl's main packages in /pk. Runs the
# commands of the readme-single-machine branch as written:
#   MODE=one-machine  pacman -S osctrl osquery, osctrl.target, the admin user, the UI
#   MODE=move         an environment made as deploy/provision.sh makes it, then the
#                     README's two `install` lines before osctrl.target
set -u
ok(){ echo "  ok  $*"; }; no(){ echo "  NO  $*"; }
until_ok(){ local n=$1; shift; for _ in $(seq "$n"); do "$@" >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }
psqlq(){ sudo -u postgres psql -d osctrl -Atc "$1" 2>/dev/null; }
systemctl is-system-running --wait >/dev/null 2>&1 || true
pacman -Syu --noconfirm --needed osquery sudo >/dev/null 2>&1 && ok "osquery $(pacman -Q osquery | cut -d' ' -f2) installed"
# Stands for `sudo pacman -S osctrl osquery`: the repository is not live yet.
pacman -U --noconfirm /pk/osctrl_*_all.pkg.tar.zst /pk/osctrl-frontend_*_all.pkg.tar.zst /pk/osctrl-tls_*_amd64.pkg.tar.zst /pk/osctrl-api_*_amd64.pkg.tar.zst /pk/osctrl-cli_*_amd64.pkg.tar.zst >/dev/null 2>&1 && ok "osctrl $(pacman -Q osctrl | cut -d' ' -f2) installed from main's snapshot packages"
if [ "$MODE" = move ]; then
  systemctl start osctrl-initdb osctrl-db osctrl-migrate >/dev/null 2>&1 && ok "database made and migrated (osctrl-initdb, -db, -migrate only)"
  mkdir -p /etc/nginx/certs && openssl req -x509 -newkey rsa:2048 -sha256 -days 30 -nodes -keyout /etc/nginx/certs/osctrl.key -out /etc/nginx/certs/osctrl.crt -subj /CN=localhost -addext subjectAltName=DNS:localhost,IP:127.0.0.1 >/dev/null 2>&1
  sudo -u osctrl /opt/osctrl/bin/osctrl-cli --db --db-file /opt/osctrl/config/api.yml env add --name local --hostname localhost:8443 --certificate /etc/nginx/certs/osctrl.crt >/dev/null 2>&1 && ok "environment local added with its certificate in /etc/nginx/certs, as provision.sh does"
  # The README's two lines, as written:
  sudo install -m 0640 -o root -g osctrl /etc/nginx/certs/osctrl.key /opt/osctrl/config/osctrl.key && \
  sudo install -m 0644 /etc/nginx/certs/osctrl.crt /opt/osctrl/config/osctrl.crt && ok "README: key and certificate copied to /opt/osctrl/config"
fi
sudo systemctl enable --now osctrl.target >/dev/null 2>&1 && ok "README: systemctl enable --now osctrl.target"
until_ok 60 curl -fsSk https://127.0.0.1:8444/ && ok "README: the UI answers at https://127.0.0.1:8444"
pw=$(openssl rand -hex 12)
sudo -u osctrl /opt/osctrl/bin/osctrl-cli --db --db-file /opt/osctrl/config/api.yml \
    user add --admin --username admin --fullname admin --environment local --password "$pw" >/dev/null && ok "README: the admin user command"
token=$(curl -fsSk -X POST https://127.0.0.1:8444/api/v1/login/local -H 'Content-Type: application/json' -d "{\"username\":\"admin\",\"password\":\"$pw\"}" | sed -n 's/.*"token":"\([^"]*\)".*/\1/p')
[ -n "$token" ] && ok "logged in through the UI's /api/ as admin" || no "login"
host=$(cat /proc/sys/kernel/hostname)
t0=$(date +%s); until_ok 600 test "$(psqlq "SELECT count(*) FROM osquery_nodes WHERE hostname='$host'")" = 1 && ok "this machine's osqueryd enrolled after $(( $(date +%s) - t0 )) s, osctrl-tls refused it $(journalctl --no-pager -u osctrl-tls | grep -c "invalid enrolling secret") time(s) first" || { no "not enrolled"; journalctl --no-pager -u osctrl-enroll -u osctrl-osqueryd | tail -25; }
if [ "$MODE" = move ]; then
  journalctl --no-pager -u osctrl-env | grep -q "exec-condition" && ok "osctrl-env skipped: environment already there"
  served=$(echo | openssl s_client -connect 127.0.0.1:8443 2>/dev/null | openssl x509 -noout -fingerprint -sha256 2>/dev/null | cut -d= -f2)
  stored=$(psqlq "SELECT certificate FROM tls_environments WHERE name='local'" | openssl x509 -noout -fingerprint -sha256 2>/dev/null | cut -d= -f2)
  [ -n "$served" ] && [ "$served" = "$stored" ] && ok "stored certificate is the one served (${served:0:20})" || no "stored certificate differs from served (served ${served:0:20}, stored ${stored:0:20})"
fi
