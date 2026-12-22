#!/bin/bash
# The shared sysusers-tmpfiles branch on every family, each run with its log.
set -u
S=/tmp/claude-1000/s/607395163795/scratchpad/branches
b=sysusers-tmpfiles
run(){ log=$1; shift; "$@" > "$S/$log" 2>&1; echo "$log: $(grep -E '^(PASS|FAIL)|fails=|^FAIL' "$S/$log" | tail -1)"; }
# from the v0.7.1 release, services running: main first, as the baseline of the check itself
run test-main-upgrade-from-v0.7.1-debian-stable.log bash "$S/run-upgrade.sh" debian:stable main
run test-$b-upgrade-from-v0.7.1-debian-stable.log bash "$S/run-upgrade.sh" debian:stable $b
run test-main-upgrade-from-v0.7.1-fedora-latest.log bash "$S/run-upgrade.sh" fedora:latest main
run test-$b-upgrade-from-v0.7.1-fedora-latest.log bash "$S/run-upgrade.sh" fedora:latest $b
run test-$b-upgrade-from-v0.7.1-almalinux-9.log bash "$S/run-upgrade.sh" almalinux:9 $b
# osctrl's own install-test.sh
run test-$b-install-test-debian-stable.log bash "$S/run-his.sh" debian:stable $b
run test-$b-install-test-debian-stable-over-main.log bash "$S/run-his.sh" debian:stable $b main
run test-$b-install-test-debian-stable-over-v0.7.1.log bash "$S/run-his.sh" debian:stable $b v0.7.1
run test-$b-install-test-debian12.log bash "$S/run-his.sh" debian:12 $b
run test-$b-install-test-fedora-latest.log bash "$S/run-his.sh" fedora:latest $b
run test-$b-install-test-fedora-latest-over-v0.7.1.log bash "$S/run-his.sh" fedora:latest $b v0.7.1
run test-$b-install-test-almalinux-9.log bash "$S/run-his.sh" almalinux:9 $b
run test-$b-install-test-arch.log bash "$S/run-his.sh" archlinux:latest $b
run test-$b-install-test-arch-over-main.log bash "$S/run-his.sh" archlinux:latest $b main
run test-$b-pacman-fresh.log bash "$S/run-pacman.sh" $b
run test-$b-pacman-over-main.log bash "$S/run-pacman.sh" $b main
