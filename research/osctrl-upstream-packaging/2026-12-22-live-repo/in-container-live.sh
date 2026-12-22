#!/bin/bash
# Runs inside a throwaway archlinux systemd container. osctrl's live pacman repository,
# set up with the steps https://packages.osctrl.net/arch/ publishes, as written.
#   MODE=fresh  its steps, then osquery, osctrl.target, enrollment, a query, off, removal
#   MODE=move   osctrl-arch 0.7.1-2 running first, then its removal, the key and certificate
#               kept, and his packages over the same database
set -u
ok(){ echo "  ok  $*"; }; no(){ echo "  NO  $*"; }
until_ok(){ local n=$1; shift; for _ in $(seq "$n"); do "$@" >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }
psqlq(){ sudo -u postgres psql -d osctrl -Atc "$1" 2>/dev/null; }
host=$(cat /proc/sys/kernel/hostname)
enrolled(){ [ "$(psqlq "SELECT count(*) FROM osquery_nodes WHERE hostname='$host'")" = 1 ]; }
FPR=65BCBECF245E32211E85E34963F8630C70B589C1   # as https://packages.osctrl.net/arch/ shows it
systemctl is-system-running --wait >/dev/null 2>&1 || true
pacman-key --init >/dev/null 2>&1
pacman -Syu --noconfirm --needed sudo gnupg >/dev/null 2>&1 && ok "sudo, gnupg"
if [ "$MODE" = move ]; then
  curl -fsSL https://grenudi.github.io/osctrl-arch/key.asc -o /tmp/k.asc && pacman-key --add /tmp/k.asc >/dev/null 2>&1 && pacman-key --lsign-key B56544700E568C00613D8C329ACDD0882B1B1821 >/dev/null 2>&1
  printf '[osctrl]\nServer = https://grenudi.github.io/osctrl-arch/arch/$arch\nSigLevel = Required\n' >> /etc/pacman.conf
  pacman -Sy --noconfirm --needed osctrl osquery >/dev/null 2>&1 && ok "osctrl-arch $(pacman -Q osctrl | cut -d' ' -f2) installed, with osquery" || no "osctrl-arch install"
  systemctl enable --now osctrl.target >/dev/null 2>&1
  until_ok 180 enrolled && ok "osctrl-arch: node enrolled" || no "osctrl-arch: not enrolled"
  old=$(openssl x509 -in /etc/osctrl/tls/osctrl.crt -noout -fingerprint -sha256 | cut -d= -f2)
  # a section after osctrl-arch's, to show the README's sed takes out only its three lines
  printf '\n[after-osctrl]\nServer = https://example.invalid/$arch\n' >> /etc/pacman.conf
  before=$(wc -l < /etc/pacman.conf)
  # the move steps, exactly as osctrl-arch's final README gives them
  sudo systemctl disable --now osctrl.target >/dev/null 2>&1; sleep 10
  sudo -u postgres pg_dump osctrl > ~/osctrl-$(date +%F).sql && ok "README: database backed up ($(wc -c < ~/osctrl-$(date +%F).sql) bytes)"
  sudo install -d -m 0700 /root/osctrl-arch-keep && sudo cp -a /etc/osctrl/tls/osctrl.key /etc/osctrl/tls/osctrl.crt /root/osctrl-arch-keep/ && ok "README: key and certificate kept"
  sudo pacman -R --noconfirm osctrl >/dev/null 2>&1 && ok "README: osctrl-arch removed; database kept: $(psqlq "SELECT count(*) FROM osquery_nodes") node(s)" || no "osctrl-arch removal"
  sudo sed -i '/^\[osctrl\]$/{N;N;/grenudi\.github\.io\/osctrl-arch/d}' /etc/pacman.conf
  after=$(wc -l < /etc/pacman.conf)
  ! grep -q 'grenudi.github.io/osctrl-arch' /etc/pacman.conf && grep -q '^\[after-osctrl\]$' /etc/pacman.conf && [ $((before - after)) = 3 ] && ok "README: the sed took out exactly osctrl-arch's 3 lines; the next section stays" || no "the sed: $((before - after)) lines out"
  sed -i '/^\[after-osctrl\]$/,+1d' /etc/pacman.conf
fi
# --- his published steps, as written (https://packages.osctrl.net/arch/)
curl -fsSL -o /tmp/osctrl.asc https://packages.osctrl.net/arch/osctrl.asc && ok "key downloaded"
got=$(gpg --show-keys --with-colons /tmp/osctrl.asc 2>/dev/null | awk -F: '/^fpr/ {print $10; exit}')
[ "$got" = "$FPR" ] && ok "the key's fingerprint is the one the page shows: $got" || no "fingerprint differs: key $got, page $FPR"
sudo pacman-key --add /tmp/osctrl.asc >/dev/null 2>&1 && sudo pacman-key --lsign-key $FPR >/dev/null 2>&1 && ok "key added and locally signed"
printf '[osctrl]\nSigLevel = Required\nServer = https://packages.osctrl.net/arch/$arch\n' | sudo tee -a /etc/pacman.conf >/dev/null
sudo pacman -Syu --noconfirm osctrl > /tmp/u.log 2>&1 && ok "pacman -Syu osctrl: $(pacman -Q osctrl osctrl-tls osctrl-api osctrl-cli osctrl-frontend | tr '\n' ' ')" || { no "pacman -Syu osctrl"; tail -8 /tmp/u.log; }
grep -iE "warning|error" /tmp/u.log | sed 's/^/    pacman: /' | head -6
sudo pacman -S --noconfirm --needed osctrl osquery >/dev/null 2>&1 && ok "pacman -S osctrl osquery: osquery $(pacman -Q osquery | cut -d' ' -f2)" || no "osquery"
pacman -Si osctrl 2>/dev/null | grep -E "^(Repository|Version)" | sed 's/^/    /'
if [ "$MODE" = move ]; then
  sudo install -m 0640 -o root -g osctrl /root/osctrl-arch-keep/osctrl.key /opt/osctrl/config/osctrl.key && sudo install -m 0644 /root/osctrl-arch-keep/osctrl.crt /opt/osctrl/config/osctrl.crt && ok "README: the kept key and certificate put in /opt/osctrl/config"
fi
ok "config owners: $(stat -c '%U:%G %a' /opt/osctrl/config /opt/osctrl/config/tls.yml /opt/osctrl/config/api.yml | tr '\n' ' ')"
sudo systemctl enable --now osctrl.target >/dev/null 2>&1 || no "enable osctrl.target"
sleep 5
for u in osctrl-initdb osctrl-db osctrl-keys osctrl-migrate osctrl-env osctrl-enroll osctrl-tls osctrl-api osctrl-web osctrl-osqueryd; do printf '    %-16s %s/%s\n' $u "$(systemctl show -p ActiveState --value $u)" "$(systemctl show -p Result --value $u)"; done
[ "$MODE" = move ] && { journalctl --no-pager -u osctrl-env | grep -q "exec-condition" && ok "osctrl-env skipped: environment already there"; }
until_ok 180 enrolled && ok "node $host enrolled" || { no "not enrolled"; journalctl --no-pager -u osctrl-osqueryd | tail -5; }
uuid=$(psqlq "SELECT uuid FROM osquery_nodes WHERE hostname='$host'")
sudo -u osctrl /opt/osctrl/bin/osctrl-cli --db --db-file /opt/osctrl/config/api.yml query run --env local --uuid "$uuid" --query "SELECT version FROM osquery_info" >/dev/null 2>&1 && ok "query started" || no "query run"
t0=$(date +%s); answered(){ [ "$(psqlq "SELECT count(*) FROM distributed_queries WHERE executions > 0")" != 0 ]; }
until_ok 240 answered && ok "query answered after $(( $(date +%s) - t0 )) s" || no "query not answered"
served=$(echo | openssl s_client -connect 127.0.0.1:8443 2>/dev/null | openssl x509 -noout -fingerprint -sha256 2>/dev/null | cut -d= -f2)
stored=$(psqlq "SELECT certificate FROM tls_environments WHERE name='local'" | openssl x509 -noout -fingerprint -sha256 2>/dev/null | cut -d= -f2)
[ -n "$served" ] && [ "$served" = "$stored" ] && ok "environment's stored certificate is the one served" || no "stored certificate differs from served (served ${served:0:20}, stored ${stored:0:20})"
[ "$MODE" = move ] && { [ "$served" = "$old" ] && ok "and it is osctrl-arch's certificate, kept through the move" || no "served is not osctrl-arch's certificate"; }
pw=$(openssl rand -hex 12)
sudo -u osctrl /opt/osctrl/bin/osctrl-cli --db --db-file /opt/osctrl/config/api.yml user add --admin --username admin2 --fullname admin2 --environment local --password "$pw" >/dev/null 2>&1
token=$(curl -fsSk -X POST https://127.0.0.1:8444/api/v1/login/local -H 'Content-Type: application/json' -d "{\"username\":\"admin2\",\"password\":\"$pw\"}" | sed -n 's/.*"token":"\([^"]*\)".*/\1/p')
[ -n "$token" ] && ok "the UI at https://127.0.0.1:8444 logs in an admin" || no "UI login"
sudo systemctl disable --now osctrl.target >/dev/null 2>&1; sleep 10
left=$(for u in osctrl-tls osctrl-api osctrl-web osctrl-osqueryd; do systemctl is-active $u; done | grep -c '^active')
[ "$left" = 0 ] && ok "off: nothing of osctrl running" || no "$left service(s) still active"
sudo pacman -R --noconfirm osctrl osctrl-frontend osctrl-tls osctrl-api osctrl-cli >/dev/null 2>&1 && ok "removed"; echo "    left in /opt/osctrl/config: $(ls /opt/osctrl/config 2>/dev/null | tr '\n' ' ')"
