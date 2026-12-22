#!/bin/bash
# run-pacman.sh NEW [OLD]: pacman install (over OLD), upgrade to itself, removal;
# prints pacman's warnings and the account, folder and config owners.
set -u
S=/tmp/claude-1000/s/607395163795/scratchpad/branches
new=$1; old=${2:-}
N=osctrl-pac-$new-${old:-fresh}
docker rm -f "$N" >/dev/null 2>&1
docker run -d --name "$N" --privileged --cgroupns=private --tmpfs /run --tmpfs /tmp \
  -v "$S/pk-$new:/new:ro" -v "$S/pk-${old:-$new}:/old:ro" archlinux:latest /usr/lib/systemd/systemd >/dev/null
docker exec -e OLD="$old" "$N" bash -c '
set -u
sleep 3; systemctl is-system-running --wait >/dev/null 2>&1
pacman -Syu --noconfirm --needed postgresql valkey nginx openssl >/dev/null 2>&1 || echo "    prerequisites failed"
list() { ls "$1"/*_amd64.pkg.tar.zst "$1"/*_all.pkg.tar.zst | grep -v osctrl-mcp; }
state() {
  echo "    account: $(getent passwd osctrl | cut -d: -f1,6,7) group: $(getent group osctrl | cut -d: -f1)"
  echo "    folder:  $(stat -c "%U:%G %a" /opt/osctrl/config)"
  for f in tls.yml tls.yml.example api.yml api.yml.example osctrl-web.conf; do echo "    $f: $(stat -c "%U:%G %a" /opt/osctrl/config/$f)"; done
}
step() { echo "== $1"; out=$(pacman -U --noconfirm $(list $2) 2>&1); rc=$?; echo "$out" | grep -iE "warning|error|differ|::" | sed "s/^/    pacman: /"; echo "    rc=$rc"; state; }
if [ -n "$OLD" ]; then step "install $OLD" /old; step "upgrade to this branch" /new; else step "install" /new; step "reinstall (pacman runs it as an upgrade)" /new; fi
echo "== remove"; out=$(pacman -Rn --noconfirm osctrl osctrl-frontend osctrl-cli osctrl-api osctrl-tls 2>&1); echo "    rc=$?"; echo "$out" | grep -iE "warning|error" | sed "s/^/    pacman: /"
echo "    units left: $(ls /usr/lib/systemd/system | grep -c osctrl)"
'
docker rm -f "$N" >/dev/null
