#!/bin/bash
# Inside a throwaway archlinux systemd container: this lab machine's osctrl as it is (osctrl-arch 0.7.1-2,
# [osctrl] then [grenudi], which also serves osctrl 0.7.1-2), then osctrl-move.sh as the author would run it:
# dry run, move now, check, rollback now, and the old state checked once more.
set -u
ok(){ echo "  ok  $*"; }; no(){ echo "  NO  $*"; }
until_ok(){ local n=$1; shift; for _ in $(seq "$n"); do "$@" >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }
psqlq(){ runuser -u postgres -- psql -X -d osctrl -Atc "$1" 2>/dev/null; }
host=$(cat /proc/sys/kernel/hostname)
enrolled(){ [ "$(psqlq "SELECT count(*) FROM osquery_nodes WHERE hostname='$host'")" = 1 ]; }
M=/t/osctrl-move.sh
systemctl is-system-running --wait >/dev/null 2>&1 || true
pacman-key --init >/dev/null 2>&1
pacman -Syu --noconfirm --needed gnupg diffutils >/dev/null 2>&1 && ok "base ready"
curl -fsSL https://grenudi.github.io/osctrl-arch/key.asc -o /tmp/k.asc && pacman-key --add /tmp/k.asc >/dev/null 2>&1 && pacman-key --lsign-key B56544700E568C00613D8C329ACDD0882B1B1821 >/dev/null 2>&1
curl -fsSL https://grenudi.github.io/arch-repository/key.asc -o /tmp/g.asc && pacman-key --add /tmp/g.asc >/dev/null 2>&1 && pacman-key --lsign-key 9D20247C632A47A6AEEA6753C388B6405FCCD5BE >/dev/null 2>&1
printf '[osctrl]\nServer = https://grenudi.github.io/osctrl-arch/arch/$arch\nSigLevel = Required\n\n[grenudi]\nServer = https://grenudi.github.io/arch-repository/$arch\nSigLevel = Required\n' >> /etc/pacman.conf
pacman -Sy --noconfirm --needed osctrl osquery >/dev/null 2>&1 && ok "osctrl-arch $(pacman -Q osctrl | cut -d' ' -f2) and osquery installed; osctrl in: $(pacman -Sl | awk '$2=="osctrl" {print $1"/"$3}' | tr '\n' ' ')" || no "osctrl-arch install"
systemctl enable --now osctrl.target >/dev/null 2>&1
until_ok 180 enrolled && ok "osctrl-arch: node enrolled" || no "osctrl-arch: not enrolled"
runuser -u osctrl -- osctrl-cli-db user add --admin --username admin --fullname admin --environment local --password "$(openssl rand -hex 12)" >/dev/null && ok "admin user, as on the lab machine"
