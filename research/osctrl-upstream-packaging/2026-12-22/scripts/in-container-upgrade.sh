#!/bin/bash
# Runs as root in a throwaway Debian or Fedora systemd container (osctrl's
# install-test image). /old holds osctrl's v0.7.1 release packages, /new a
# branch's. Installs v0.7.1's osctrl-tls, osctrl-api and osctrl-cli, sets up a
# local database and Valkey/Redis so both services run, then upgrades to /new
# with the services running, and compares the account, the owners and the
# services before and after; then restarts them, and removes the packages.
set -u
ok(){ echo "  ok  $*"; }; no(){ echo "  NO  $*"; fails=$((fails+1)); }; fails=0
until_ok(){ local n=$1; shift; for _ in $(seq "$n"); do "$@" >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }
until_ok 60 test -S /run/systemd/private; timeout 120 systemctl is-system-running --wait >/dev/null 2>&1
arch=amd64
if command -v dnf >/dev/null; then
  pm=dnf; ext=rpm
  dnf install -y -q postgresql-server openssl procps-ng util-linux diffutils >/dev/null 2>&1 || no "prerequisites"
  kv=valkey; dnf install -y -q valkey >/dev/null 2>&1 || { kv=redis; dnf install -y -q redis >/dev/null 2>&1 || no "valkey or redis"; }
  postgresql-setup --initdb >/dev/null 2>&1; systemctl enable --now postgresql $kv >/dev/null 2>&1
  inst(){ dnf install -y -q "$@"; }; rm_(){ dnf remove -y -q "$@"; }
else
  pm=apt; ext=deb; export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq && apt-get install -y -qq postgresql redis-server openssl curl procps sudo >/dev/null 2>&1 || no "prerequisites"
  systemctl enable --now postgresql redis-server >/dev/null 2>&1
  inst(){ apt-get install -y -q -o Dpkg::Options::=--force-confold --allow-downgrades "$@"; }; rm_(){ apt-get purge -y -q "$@"; }
fi
ok "$(. /etc/os-release; echo "$PRETTY_NAME"), $(rpm --version 2>/dev/null || dpkg --version | head -1), $(systemd-sysusers --version 2>/dev/null | head -1)"
pkgs(){ for p in osctrl-tls osctrl-api osctrl-cli; do ls "$1"/${p}_*_linux_${arch}.${ext}; done; }
state(){
  echo "account $(getent passwd osctrl) | group $(getent group osctrl)"
  echo "folder $(stat -c '%U:%G %a' /opt/osctrl/config)"
  for f in tls.yml tls.yml.example api.yml api.yml.example; do echo "$f $(stat -c '%U:%G %a' /opt/osctrl/config/$f)"; done
  for s in osctrl-tls osctrl-api; do echo "$s $(systemctl is-enabled $s) $(systemctl is-active $s) pid=$(systemctl show -p MainPID --value $s)"; done
}
cli=(setpriv --reuid=osctrl --regid=osctrl --init-groups /opt/osctrl/bin/osctrl-cli --db --db-file /opt/osctrl/config/api.yml)

# --- v0.7.1, running
inst $(pkgs /old) >/tmp/old.log 2>&1 && ok "v0.7.1 installed: $(rpm -q osctrl-tls 2>/dev/null || dpkg-query -W -f '${Version}' osctrl-tls)" || { no "v0.7.1 install"; tail -5 /tmp/old.log; }
setpriv --reuid=postgres --regid=postgres --init-groups psql -X -q -c "CREATE ROLE osctrl LOGIN" -c "CREATE DATABASE osctrl OWNER osctrl" >/dev/null 2>&1
sed -i "s/^  jwtSecret: \"\"$/  jwtSecret: \"$(openssl rand -hex 32)\"/" /opt/osctrl/config/api.yml
"${cli[@]}" migrate >/tmp/migrate.log 2>&1 || true
systemctl enable --now osctrl-tls osctrl-api >/dev/null 2>&1
until_ok 60 systemctl is-active -q osctrl-tls osctrl-api && ok "v0.7.1's osctrl-tls and osctrl-api running" || { no "services not running"; journalctl --no-pager -u osctrl-api -n 15; }
state > /tmp/before

# --- the branch, over it, with the services running
inst $(pkgs /new) >/tmp/new.log 2>&1 && ok "upgraded to $(rpm -q osctrl-tls 2>/dev/null || dpkg-query -W -f '${Version}' osctrl-tls)" || { no "upgrade"; tail -8 /tmp/new.log; }
grep -iE "warn|error|fail" /tmp/new.log | grep -v "^Get:" | sed 's/^/    package manager: /' | head -5
state > /tmp/after
if diff /tmp/before /tmp/after >/dev/null; then ok "account, group, folder, config owners and running services the same after the upgrade (same MainPIDs)"; else no "changed by the upgrade:"; diff /tmp/before /tmp/after | sed 's/^/    /'; fi
sed 's/^/    /' /tmp/after
systemctl restart osctrl-tls osctrl-api; until_ok 60 systemctl is-active -q osctrl-tls osctrl-api && ok "restarted on the new binaries: both active" || no "restart"
api_up(){ [ "$(curl -s -o /dev/null -w "%{http_code}" http://127.0.0.1:9002/)" != 000 ]; }; until_ok 30 api_up; code=$(curl -s -o /dev/null -w "%{http_code}" http://127.0.0.1:9002/); [ "$code" != 000 ] && ok "osctrl-api answers on 127.0.0.1:9002 (HTTP $code)" || { no "osctrl-api does not answer"; ss -ltnp 2>/dev/null | grep -E "9000|9002" ; journalctl --no-pager -u osctrl-api -n 12 | cut -c1-200; }

# --- removal
rm_ osctrl-tls osctrl-api osctrl-cli >/tmp/rm.log 2>&1 && ok "removed" || no "removal"
test -z "$(find /usr/lib/systemd/system /lib/systemd/system -name 'osctrl*' 2>/dev/null)" && ok "no units left" || no "units left"
getent passwd osctrl >/dev/null && ok "the shared osctrl account is kept" || no "account gone"
echo "fails=$fails"
