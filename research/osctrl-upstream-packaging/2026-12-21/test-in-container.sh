#!/bin/bash
# Runs inside a throwaway archlinux systemd container. MODE=fresh | migrate. /pk holds his packages.
set -u
ok(){ echo "  ok  $*"; }; no(){ echo "  NO  $*"; }
until_ok(){ local n=$1; shift; for _ in $(seq "$n"); do "$@" >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }
psqlq(){ sudo -u postgres psql -d osctrl -Atc "$1" 2>/dev/null; }
host=$(cat /proc/sys/kernel/hostname)
enrolled(){ [ "$(psqlq "SELECT count(*) FROM osquery_nodes WHERE hostname='$host'")" = 1 ]; }
systemctl is-system-running --wait >/dev/null 2>&1 || true
pacman -Syu --noconfirm --needed osquery sudo >/dev/null 2>&1 && ok "osquery $(osqueryd --version | awk '{print $3}') installed"
if [ "$MODE" = migrate ]; then
  curl -fsSL https://grenudi.github.io/osctrl-arch/key.asc -o /tmp/k.asc && pacman-key --init >/dev/null 2>&1 && pacman-key --add /tmp/k.asc >/dev/null 2>&1 && pacman-key --lsign-key B56544700E568C00613D8C329ACDD0882B1B1821 >/dev/null 2>&1
  printf '[osctrl]\nServer = https://grenudi.github.io/osctrl-arch/arch/$arch\nSigLevel = Required\n' >> /etc/pacman.conf
  pacman -Sy --noconfirm osctrl >/dev/null 2>&1 && ok "osctrl-arch $(pacman -Q osctrl) installed" || no "osctrl-arch install"
  systemctl enable --now osctrl.target >/dev/null 2>&1
  until_ok 180 enrolled && ok "osctrl-arch: node enrolled" || no "osctrl-arch: not enrolled"
  systemctl disable --now osctrl.target >/dev/null 2>&1; sleep 10
  pacman -R --noconfirm osctrl >/dev/null 2>&1 && ok "osctrl-arch removed (pacman -R); database kept: $(psqlq "SELECT count(*) FROM osquery_nodes") node(s)" || no "osctrl-arch removal"
  sed -i '/^\[osctrl\]/,$d' /etc/pacman.conf
fi
pacman -U --noconfirm /pk/osctrl_*_all.pkg.tar.zst /pk/osctrl-frontend_*_all.pkg.tar.zst /pk/osctrl-tls_*_amd64.pkg.tar.zst /pk/osctrl-api_*_amd64.pkg.tar.zst /pk/osctrl-cli_*_amd64.pkg.tar.zst > /tmp/u.log 2>&1 && ok "his packages installed: $(pacman -Q osctrl osctrl-tls | tr '\n' ' ')" || { no "his install"; tail -5 /tmp/u.log; }
grep -i -E "warning|error" /tmp/u.log | head -3
if [ "${KEEP:-}" = 1 ]; then install -m 0640 -o root -g osctrl /etc/osctrl/tls/osctrl.key /opt/osctrl/config/osctrl.key && install -m 0644 /etc/osctrl/tls/osctrl.crt /opt/osctrl/config/osctrl.crt && ok "kept osctrl-arch certificate and key in /opt/osctrl/config"; fi
ok "config owners: $(stat -c '%U:%G %a' /opt/osctrl/config/tls.yml /opt/osctrl/config/api.yml | tr '\n' ' ')"
systemctl enable --now osctrl.target >/dev/null 2>&1 || no "enable osctrl.target"
sleep 5
for u in osctrl-initdb osctrl-db osctrl-keys osctrl-migrate osctrl-env osctrl-enroll osctrl-tls osctrl-api osctrl-web osctrl-osqueryd; do printf '    %-16s %s/%s\n' $u "$(systemctl show -p ActiveState --value $u)" "$(systemctl show -p Result --value $u)"; done
journalctl --no-pager -u osctrl-env | grep -q "exec-condition" && ok "osctrl-env skipped: environment already there"
until_ok 180 enrolled && ok "node $host enrolled" || { no "not enrolled"; journalctl --no-pager -u osctrl-osqueryd | tail -5; }
uuid=$(psqlq "SELECT uuid FROM osquery_nodes WHERE hostname='$host'")
sudo -u osctrl /opt/osctrl/bin/osctrl-cli --db --db-file /opt/osctrl/config/api.yml query run --env local --uuid "$uuid" --query "SELECT version FROM osquery_info" >/dev/null 2>&1 && ok "query started" || no "query run"
t0=$(date +%s); answered(){ [ "$(psqlq "SELECT count(*) FROM distributed_queries WHERE executions > 0")" != 0 ]; }
until_ok 240 answered && ok "query answered after $(( $(date +%s) - t0 )) s" || no "query not answered"
served=$(echo | openssl s_client -connect 127.0.0.1:8443 2>/dev/null | openssl x509 -noout -fingerprint -sha256 2>/dev/null | cut -d= -f2)
stored=$(psqlq "SELECT certificate FROM tls_environments WHERE name='local'" | openssl x509 -noout -fingerprint -sha256 2>/dev/null | cut -d= -f2)
[ -n "$served" ] && [ "$served" = "$stored" ] && ok "environment's stored certificate is the one served" || no "stored certificate differs from served (served ${served:0:20}, stored ${stored:0:20})"
/opt/osctrl/bin/osctrl-tls --help 2>&1 | grep -i -E "version|stats" | head -2
systemctl disable --now osctrl.target >/dev/null 2>&1; sleep 10
left=$(for u in osctrl-tls osctrl-api osctrl-web osctrl-osqueryd; do systemctl is-active $u; done | grep -c '^active')
[ "$left" = 0 ] && ok "off: nothing of osctrl running" || no "$left service(s) still active"
pacman -R --noconfirm osctrl osctrl-frontend osctrl-tls osctrl-api osctrl-cli >/dev/null 2>&1 && ok "removed"; ls /opt/osctrl/config 2>/dev/null | tr '\n' ' '; echo "<- left in /opt/osctrl/config"
