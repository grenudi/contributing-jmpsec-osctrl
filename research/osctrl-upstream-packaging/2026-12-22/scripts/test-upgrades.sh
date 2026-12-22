#!/bin/bash
# The upgrade runs again from osctrl's v0.7.1 release, with the fixed check (EL9 prerequisites, API probe).
set -u
S=/tmp/claude-1000/s/607395163795/scratchpad/branches
for i in ${MATRIX:-almalinux:9:main almalinux:9:sysusers-tmpfiles}; do
  img=${i%:*}; b=${i##*:}; log=test-$b-upgrade-from-v0.7.1-$(echo "$img" | tr ':' '-').log
  bash "$S/run-upgrade.sh" "$img" "$b" > "$S/$log" 2>&1
  echo "$log: $(grep 'fails=' "$S/$log")"
done
