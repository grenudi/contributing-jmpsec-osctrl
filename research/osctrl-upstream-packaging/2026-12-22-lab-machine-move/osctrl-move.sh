#!/bin/bash
# osctrl-move.sh - move this machine from osctrl-arch 0.7.1-2 to osctrl's own Arch packages
# (https://packages.osctrl.net/arch/), keeping the database, the node, its enrollment and the certificate.
#
#   osctrl-move.sh                  dry run: what is live and what each step would do (no root, changes nothing)
#   sudo osctrl-move.sh move now    the move; stops at the first step that fails
#   sudo osctrl-move.sh check       the decisive check (a temporary admin logs in and is removed again)
#   sudo osctrl-move.sh rollback now   back to osctrl-arch 0.7.1-2 from the pacman cache and the kept files
#
# Follows grenudi/osctrl-arch's final README (#15) and the steps https://packages.osctrl.net/arch/ gives, with
# one difference for this machine: [grenudi] also serves osctrl 0.7.1-2 and comes after [osctrl], so the
# [osctrl] section's Server line is changed in place (its position kept) instead of the section being
# removed and his appended after [grenudi].
set -euo pipefail

FPR=65BCBECF245E32211E85E34963F8630C70B589C1          # as https://packages.osctrl.net/arch/ shows it
PAGE=https://packages.osctrl.net/arch/
KEYURL=https://packages.osctrl.net/arch/osctrl.asc
OLD_SERVER='Server = https://grenudi.github.io/osctrl-arch/arch/$arch'
NEW_SERVER='Server = https://packages.osctrl.net/arch/$arch'
OLD_PKG=/var/cache/pacman/pkg/osctrl-0.7.1-2-x86_64.pkg.tar.zst
KEEP=${KEEP:-/root/osctrl-arch-keep}                  # mode 700, files 600; outside any repository
CONF=${PACMAN_CONF:-/etc/pacman.conf}
CFG=/opt/osctrl/config
CLI="/opt/osctrl/bin/osctrl-cli --db --db-file $CFG/api.yml"
UNITS="osctrl-tls osctrl-api osctrl-web osctrl-osqueryd"

say(){ printf '  %s\n' "$*"; }
step(){ printf '\n== %s\n' "$*"; }
stop(){ printf '  STOP  %s\n' "$*" >&2; exit 1; }
ok(){ printf '  ok    %s\n' "$*"; }
psqlq(){ runuser -u postgres -- psql -X -d osctrl -Atc "$1"; }
fp(){ openssl x509 -noout -fingerprint -sha256 "$@" | cut -d= -f2; }
served_fp(){ echo | timeout 10 openssl s_client -connect 127.0.0.1:8443 2>/dev/null | fp; }
page_fpr(){ curl -fsSL "$PAGE" | sed -e 's/<[^>]*>//g' | tr -d ' ' | grep -oE '[0-9A-F]{40}' | sort -u; }
key_fpr(){ gpg --show-keys --with-colons "$1" 2>/dev/null | awk -F: '/^fpr/ {print $10; exit}'; }
wait_for(){ local n=$1; shift; for _ in $(seq "$n"); do "$@" >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }
none_active(){ for u in $UNITS; do ! systemctl is-active -q "$u" || return 1; done; }
all_active(){ for u in $UNITS; do systemctl is-active -q "$u" || return 1; done; }
need_root(){ [ "$(id -u)" = 0 ] || stop "run it as root: sudo $0 $*"; }

dry_run(){
  step "what is live"
  say "installed: $(pacman -Q osctrl 2>/dev/null || echo 'no osctrl')"
  say "pacman.conf [osctrl]: $(grep -A2 -n '^\[osctrl\]$' "$CONF" | tr '\n' ' ')"
  say "osctrl in other repositories: $(pacman -Sl 2>/dev/null | awk '$2=="osctrl" {print $1"/"$3}' | tr '\n' ' ')"
  say "osctrl.target: $(systemctl is-active osctrl.target); $(for u in $UNITS; do printf '%s=%s ' "$u" "$(systemctl is-active "$u")"; done)"
  say "served certificate: $(served_fp)"
  say "rollback package in the cache: $(ls "$OLD_PKG" "$OLD_PKG.sig" 2>/dev/null | wc -l)/2 files"
  step "his key and page, checked now"
  local t; t=$(mktemp -d); curl -fsSL -o "$t/osctrl.asc" "$KEYURL"
  say "page shows $(page_fpr); the key is $(key_fpr "$t/osctrl.asc"); expected $FPR"
  rm -r "$t"
  step "what 'move now' does, each step stopping the run if it fails"
  say "1 check: osctrl 0.7.1-2 installed, the cached package for a rollback, one '$OLD_SERVER' under [osctrl],"
  say "  his key downloaded, its fingerprint and the page's both $FPR"
  say "2 keep in $KEEP (700, files 600): /etc/osctrl/tls/osctrl.key and .crt, jwt.env, *.env, nginx.conf,"
  say "  pacman.conf, pg_dump of osctrl, the node row and the served certificate's fingerprint"
  say "3 systemctl disable --now osctrl.target; osctrl-tls, -api, -web, -osqueryd all stopped"
  say "4 pacman -R osctrl (osctrl-arch; the database, the osctrl user and /var/lib/osctrl-osquery stay)"
  say "5 $CONF: '$OLD_SERVER' -> '$NEW_SERVER', in place; only that one line differs from the kept copy"
  say "6 pacman-key --add the downloaded key; pacman-key --lsign-key $FPR"
  say "7 pacman -Syu osctrl, interactive (it is a full system upgrade too), output kept in $KEEP/pacman-syu.log"
  say "8 carry over osctrl-arch's settings: osquery console and file explorer on, service host localhost:8443"
  say "  (tls.yml) and localhost:8444 (api.yml), passkeys for https://localhost:8444; each edit changes exactly one line"
  say "9 the kept key (0640 root:osctrl) and certificate (0644) into $CFG, before the first start"
  say "10 systemctl enable --now osctrl.target; the services up; osctrl-env skipped (environment exists)"
  step "nothing changed (dry run)"
}

move_now(){
  need_root move now
  step "1 check what is there"
  [ "$(pacman -Q osctrl)" = "osctrl 0.7.1-2" ] && ok "osctrl-arch 0.7.1-2 installed" || stop "osctrl 0.7.1-2 is not what is installed"
  [ -f "$OLD_PKG" ] && [ -f "$OLD_PKG.sig" ] && ok "rollback package in the cache" || stop "no $OLD_PKG(.sig) for a rollback"
  [ "$(grep -A2 '^\[osctrl\]$' "$CONF" | grep -cxF "$OLD_SERVER")" = 1 ] && ok "one '$OLD_SERVER' under [osctrl]" || stop "[osctrl] in $CONF is not as expected"
  [ ! -e "$KEEP" ] || stop "$KEEP exists already: a move was started before; look at it first"
  install -d -m 0700 "$KEEP"
  curl -fsSL -o "$KEEP/osctrl.asc" "$KEYURL" && ok "his key downloaded"
  [ "$(page_fpr)" = "$FPR" ] && ok "the page shows $FPR" || stop "the page's fingerprint is not $FPR"
  [ "$(key_fpr "$KEEP/osctrl.asc")" = "$FPR" ] && ok "the key's fingerprint is $FPR" || stop "the key's fingerprint is not $FPR"

  step "2 keep the key, certificate, settings and database"
  install -m 0600 /etc/osctrl/tls/osctrl.key /etc/osctrl/tls/osctrl.crt /etc/osctrl/jwt.env \
    /etc/osctrl/api.env /etc/osctrl/tls.env /etc/osctrl/setup.env /etc/osctrl/nginx.conf "$CONF" "$KEEP/"
  ok "kept: $(ls "$KEEP" | tr '\n' ' ')"
  (umask 077; runuser -u postgres -- pg_dump osctrl > "$KEEP/osctrl.sql")
  [ -s "$KEEP/osctrl.sql" ] && ok "pg_dump osctrl: $(wc -c < "$KEEP/osctrl.sql") bytes" || stop "empty pg_dump"
  (umask 077; psqlq "SELECT id, uuid, md5(node_key), created_at FROM osquery_nodes WHERE deleted_at IS NULL ORDER BY id" > "$KEEP/nodes.txt"
   psqlq "SELECT (SELECT count(*) FROM admin_users), (SELECT count(*) FROM tls_environments)" > "$KEEP/counts.txt"
   served_fp > "$KEEP/served.fp")
  [ -s "$KEEP/served.fp" ] && [ "$(cat "$KEEP/served.fp")" = "$(fp -in /etc/osctrl/tls/osctrl.crt)" ] \
    && ok "served certificate is /etc/osctrl/tls/osctrl.crt: $(cut -c1-23 "$KEEP/served.fp")" || stop "the served certificate is not osctrl.crt"
  ok "$(wc -l < "$KEEP/nodes.txt") node(s), users|environments $(cat "$KEEP/counts.txt")"
  chmod 0600 "$KEEP"/*

  step "3 turn it off"
  systemctl disable --now osctrl.target
  wait_for 30 none_active && ok "osctrl-tls, -api, -web, -osqueryd stopped" || stop "a service is still active"

  step "4 remove osctrl-arch"
  pacman -R --noconfirm osctrl
  ok "removed; $(psqlq 'SELECT count(*) FROM osquery_nodes') node(s) still in the database"

  step "5 $CONF: his Server in [osctrl]'s place"
  sed -i "/^\[osctrl\]\$/,/^\[/ s#^Server = https://grenudi\.github\.io/osctrl-arch/arch/\\\$arch\$#Server = https://packages.osctrl.net/arch/\$arch#" "$CONF"
  [ "$(diff "$KEEP/pacman.conf" "$CONF" | grep -c '^[<>]')" = 2 ] && grep -A2 '^\[osctrl\]$' "$CONF" | grep -qxF "$NEW_SERVER" \
    && ok "one line changed: $(grep -A2 '^\[osctrl\]$' "$CONF" | tr '\n' ' ')" || stop "$CONF did not change as meant"

  step "6 his key"
  pacman-key --add "$KEEP/osctrl.asc"
  pacman-key --lsign-key "$FPR"
  ok "added and locally signed"

  step "7 pacman -Syu osctrl"
  if ! pacman -Syu osctrl 2>&1 | tee "$KEEP/pacman-syu.log"; then stop "pacman -Syu osctrl failed"; fi
  ok "$(pacman -Q osctrl osctrl-tls osctrl-api osctrl-cli osctrl-frontend | tr '\n' ' ')"
  grep -F 'directory permissions differ' "$KEEP/pacman-syu.log" | sed 's/^/  pacman said: /' || say "pacman showed no 'directory permissions differ' warning"

  step "8 carry over osctrl-arch's settings"
  for e in "tls.yml|  console: false|  console: true" "tls.yml|  fileExplorer: false|  fileExplorer: true" "tls.yml|  host: osctrl.net|  host: localhost:8443" \
           "api.yml|  console: false|  console: true" "api.yml|  fileExplorer: false|  fileExplorer: true" "api.yml|  host: osctrl.net|  host: localhost:8444" \
           "api.yml|  mfaRPID: \"\"|  mfaRPID: \"localhost\"" "api.yml|  mfaOrigins: \"\"|  mfaOrigins: \"https://localhost:8444\""; do
    IFS='|' read -r f from to <<< "$e"
    [ "$(grep -cxF "$from" "$CFG/$f")" = 1 ] || stop "$f: '$from' is not there exactly once"
    sed -i "s#^$from\$#$to#" "$CFG/$f"
    [ "$(grep -cxF "$to" "$CFG/$f")" = 1 ] && ok "$f: '${to# }'" || stop "$f: '$to' not set"
  done

  step "9 the kept key and certificate"
  install -m 0640 -o root -g osctrl "$KEEP/osctrl.key" "$CFG/osctrl.key"
  install -m 0644 "$KEEP/osctrl.crt" "$CFG/osctrl.crt"
  [ "$(fp -in "$CFG/osctrl.crt")" = "$(cat "$KEEP/served.fp")" ] && ok "$CFG/osctrl.crt is the certificate served before" || stop "certificate differs"

  step "10 turn it on"
  systemctl enable --now osctrl.target
  wait_for 60 all_active && ok "$(for u in $UNITS; do printf '%s ' "$u"; done)active" || stop "not all of $UNITS active"
  journalctl -b --no-pager -u osctrl-env | grep -q exec-condition && ok "osctrl-env skipped: the environment exists" || say "osctrl-env: not seen skipped"
  step "moved; now: sudo $0 check"
}

check(){
  need_root check
  local n=0 bad=0
  pass(){ n=$((n+1)); ok "$*"; }
  fail(){ n=$((n+1)); bad=$((bad+1)); printf '  NO    %s\n' "$*"; }
  step "packages"
  for p in osctrl osctrl-tls osctrl-api osctrl-cli osctrl-frontend; do
    v=$(pacman -Qi "$p" 2>/dev/null | awk -F': ' '/^Version/ {print $2}'); k=$(pacman -Qi "$p" 2>/dev/null | awk -F': ' '/^Packager/ {print $2}')
    r=$(pacman -Sl osctrl 2>/dev/null | awk -v p="$p" '$2==p {print $1"/"$2" "$3}')
    [ "$v" = 0.7.2-1 ] && [ -n "$r" ] && pass "$p $v, packager '$k', from $r" || fail "$p: '$v' from '$r'"
  done
  grep -A2 '^\[osctrl\]$' "$CONF" | grep -qxF "$NEW_SERVER" && pass "[osctrl] is $NEW_SERVER" || fail "[osctrl] server"
  if grep -qF 'directory permissions differ' "$KEEP/pacman-syu.log" 2>/dev/null; then say "pacman warned: $(grep -F 'directory permissions differ' "$KEEP/pacman-syu.log" | sort -u | tr '\n' ' ')"; else say "pacman showed no 'directory permissions differ' warning"; fi
  say "/opt/osctrl/config is $(stat -c '%a %U:%G' $CFG)"
  step "services"
  systemctl is-active -q osctrl.target && pass "osctrl.target active" || fail "osctrl.target $(systemctl is-active osctrl.target)"
  for u in $UNITS; do systemctl is-active -q "$u" && pass "$u active" || fail "$u $(systemctl is-active "$u")"; done
  step "certificate"
  s=$(served_fp); e=$(psqlq "SELECT certificate FROM tls_environments WHERE name='local'" | fp)
  [ "$s" = "$(cat "$KEEP/served.fp")" ] && pass "served on 8443: the same as before the move ($(echo "$s" | cut -c1-23))" || fail "served $s, before $(cat "$KEEP/served.fp")"
  [ "$e" = "$s" ] && pass "environment local hands out the served certificate" || fail "environment's certificate $e"
  c=$(sed -n 's/^--tls_server_certs=//p' /run/osctrl-enroll/osquery.flags)
  [ -n "$c" ] && [ "$(fp -in "$c")" = "$s" ] && pass "osqueryd's flags trust that certificate ($c)" || fail "osqueryd's flags certificate: '$c'"
  step "node"
  now=$(psqlq "SELECT id, uuid, md5(node_key), created_at FROM osquery_nodes WHERE deleted_at IS NULL ORDER BY id")
  [ "$now" = "$(cat "$KEEP/nodes.txt")" ] && pass "the same node(s), same id, uuid, node key and enrollment time: $(echo "$now" | cut -d'|' -f1,2 | tr '\n' ' ')" || fail "nodes now: $now; before: $(cat "$KEEP/nodes.txt")"
  uuid=$(head -1 "$KEEP/nodes.txt" | cut -d'|' -f2); t0=$(date '+%F %T')
  seen(){ [ "$(psqlq "SELECT count(*) FROM osquery_nodes WHERE uuid='$uuid' AND last_seen > '$t0'")" = 1 ]; }
  wait_for 120 seen && pass "node $uuid checks in after the move" || fail "node not seen since $t0"
  [ "$(psqlq "SELECT (SELECT count(*) FROM admin_users), (SELECT count(*) FROM tls_environments)")" = "$(cat "$KEEP/counts.txt")" ] && pass "users and environments as before: $(cat "$KEEP/counts.txt")" || fail "users|environments"
  step "API, web UI, live query"
  [ "$(curl -sk -o /dev/null -w '%{http_code}' https://127.0.0.1:8444/)" = 200 ] && pass "web UI answers on https://127.0.0.1:8444" || fail "web UI"
  pw=$(openssl rand -hex 16); u=movecheck$(date +%s)
  runuser -u osctrl -- $CLI user add --admin --username "$u" --fullname "move check" --environment local --password "$pw" >/dev/null
  token=$(curl -fsSk -X POST https://127.0.0.1:8444/api/v1/login/local -H 'Content-Type: application/json' -d "{\"username\":\"$u\",\"password\":\"$pw\"}" | sed -n 's/.*"token":"\([^"]*\)".*/\1/p')
  [ -n "$token" ] && pass "the API logs in an admin (temporary user $u)" || fail "API login"
  [ -n "$token" ] && [ "$(curl -sk -o /dev/null -w '%{http_code}' -H "Authorization: Bearer $token" https://127.0.0.1:8444/api/v1/nodes/local/all)" = 200 ] && pass "the API lists nodes with that login" || fail "API nodes list"
  runuser -u osctrl -- $CLI user delete --username "$u" >/dev/null && pass "temporary user $u removed" || fail "remove $u"
  q0=$(psqlq "SELECT count(*) FROM distributed_queries WHERE executions > 0")
  runuser -u osctrl -- $CLI query run --env local --uuid "$uuid" --query "SELECT version FROM osquery_info" >/dev/null
  answered(){ [ "$(psqlq "SELECT count(*) FROM distributed_queries WHERE executions > 0")" -gt "$q0" ]; }
  t1=$(date +%s); wait_for 240 answered && pass "a live query answered after $(( $(date +%s) - t1 )) s" || fail "live query not answered"
  step "journal since the start"
  since=$(systemctl show -p ActiveEnterTimestamp --value osctrl.target)
  lines=$(journalctl --no-pager -q --since "$since" -u osctrl-tls -u osctrl-api -u osctrl-web -u osctrl-osqueryd -u osctrl-keys -u osctrl-env -u osctrl-enroll -u osctrl-migrate -u osctrl-db \
          | grep -iE 'error|fail|panic|fatal|warn' | grep -v 'record not found' || true)
  [ -z "$lines" ] && pass "no error, failure, panic or warning lines since $since" || { fail "$(echo "$lines" | wc -l) error-like line(s):"; echo "$lines" | head -20 | sed 's/^/      /'; }
  step "counted: $((n-bad)) of $n passed"
  [ "$bad" = 0 ]
}

rollback_now(){
  need_root rollback now
  [ -f "$KEEP/pacman.conf" ] && [ -f "$KEEP/osctrl.sql" ] && [ -f "$KEEP/osctrl.key" ] || stop "nothing kept in $KEEP to roll back to"
  step "1 his osctrl off and removed"
  systemctl disable --now osctrl.target || true
  wait_for 30 none_active && ok "stopped" || stop "a service is still active"
  pkgs=$(pacman -Qq osctrl osctrl-tls osctrl-api osctrl-cli osctrl-frontend osctrl-mcp 2>/dev/null || true)
  [ -z "$pkgs" ] || pacman -R --noconfirm $pkgs
  ok "removed: $(echo ${pkgs:-nothing})"
  step "2 pacman.conf back, osctrl-arch 0.7.1-2 from the cache"
  install -m 0644 "$KEEP/pacman.conf" "$CONF" && ok "$CONF restored"
  pacman -U --noconfirm "$OLD_PKG" && ok "$(pacman -Q osctrl)"
  step "3 the kept key, certificate and settings"
  install -d -m 0750 -o root -g osctrl /etc/osctrl/tls
  install -m 0640 -o root -g osctrl "$KEEP/osctrl.key" /etc/osctrl/tls/osctrl.key
  install -m 0644 "$KEEP/osctrl.crt" /etc/osctrl/tls/osctrl.crt
  install -m 0600 "$KEEP/jwt.env" /etc/osctrl/jwt.env
  install -m 0644 "$KEEP/api.env" "$KEEP/tls.env" "$KEEP/setup.env" "$KEEP/nginx.conf" /etc/osctrl/
  ok "restored in /etc/osctrl"
  step "4 the database as it was before the move"
  runuser -u postgres -- dropdb --force osctrl
  runuser -u postgres -- createdb -O osctrl osctrl
  runuser -u postgres -- psql -X -q -v ON_ERROR_STOP=1 -d osctrl < "$KEEP/osctrl.sql" >/dev/null
  [ "$(psqlq "SELECT id, uuid, md5(node_key), created_at FROM osquery_nodes WHERE deleted_at IS NULL ORDER BY id")" = "$(cat "$KEEP/nodes.txt")" ] && ok "restored: the same node(s)" || stop "restored database's nodes differ"
  step "5 on again"
  systemctl enable --now osctrl.target
  wait_for 60 all_active && ok "active" || stop "not all of $UNITS active"
  [ "$(served_fp)" = "$(cat "$KEEP/served.fp")" ] && ok "serving the same certificate" || stop "certificate differs"
  step "rolled back; $KEEP stays for a later try (rename it before 'move now' again)"
}

case "${1:-} ${2:-}" in
  " "|"dry-run ") dry_run ;;
  "move now") move_now ;;
  "check "*) check ;;
  "rollback now") rollback_now ;;
  *) stop "usage: $0 [dry-run] | move now | check | rollback now" ;;
esac
