#!/bin/bash
# Throwaway archlinux systemd container. An environment "local" made by another route (as osctrl's
# deploy/provision.sh does: its own certificate in /etc/nginx/certs), then his osctrl package's osctrl.target.
set -u
ok(){ echo "  ok  $*"; }; no(){ echo "  NO  $*"; }
until_ok(){ local n=$1; shift; for _ in $(seq "$n"); do "$@" >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }
psqlq(){ sudo -u postgres psql -d osctrl -Atc "$1" 2>/dev/null; }
systemctl is-system-running --wait >/dev/null 2>&1 || true
pacman -Syu --noconfirm --needed osquery sudo >/dev/null 2>&1 && ok "osquery installed"
pacman -U --noconfirm /pk/osctrl_*_all.pkg.tar.zst /pk/osctrl-frontend_*_all.pkg.tar.zst /pk/osctrl-tls_*_amd64.pkg.tar.zst /pk/osctrl-api_*_amd64.pkg.tar.zst /pk/osctrl-cli_*_amd64.pkg.tar.zst >/dev/null 2>&1 && ok "his packages installed"
systemctl start osctrl-initdb osctrl-db osctrl-migrate >/dev/null 2>&1 && ok "database made and migrated (osctrl-initdb, -db, -migrate only)"
mkdir -p /etc/nginx/certs && openssl req -x509 -newkey rsa:2048 -sha256 -days 30 -nodes -keyout /etc/nginx/certs/osctrl.key -out /etc/nginx/certs/osctrl.crt -subj /CN=localhost -addext subjectAltName=DNS:localhost,IP:127.0.0.1 >/dev/null 2>&1
sudo -u osctrl /opt/osctrl/bin/osctrl-cli --db --db-file /opt/osctrl/config/api.yml env add --name local --hostname localhost:8443 --certificate /etc/nginx/certs/osctrl.crt >/dev/null 2>&1 && ok "environment local added with its own certificate in /etc/nginx/certs, as provision.sh#L705-L722 does"
systemctl enable --now osctrl.target >/dev/null 2>&1
journalctl --no-pager -u osctrl-env | grep -q "exec-condition" && ok "osctrl-env skipped: environment already there"
served=$(echo | openssl s_client -connect 127.0.0.1:8443 2>/dev/null | openssl x509 -noout -fingerprint -sha256 2>/dev/null | cut -d= -f2)
stored=$(psqlq "SELECT certificate FROM tls_environments WHERE name='local'" | openssl x509 -noout -fingerprint -sha256 2>/dev/null | cut -d= -f2)
[ -n "$served" ] && [ "$served" = "$stored" ] && ok "stored certificate is the one served" || no "stored certificate differs from served (served ${served:0:20}, stored ${stored:0:20})"
