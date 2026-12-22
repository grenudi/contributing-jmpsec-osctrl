#!/bin/bash
# Branches 1 and 2 merged (detached, not a branch to push): build, pacman check, osctrl's install test.
set -u
S=/tmp/claude-1000/s/607395163795/scratchpad/branches
cd /home/mll/build/osctrl-upstream || exit 1
git checkout -q --detach arch-sysusers-tmpfiles || exit 1
git -c user.name=test -c user.email=test@localhost merge -q --no-edit arch-config-dir-mode || exit 1
bash "$S/build.sh" combined-1-2 | tail -1
git checkout -q --detach origin/main
bash "$S/run-pacman.sh" combined-1-2 main > "$S/test-combined-1-2-pacman-over-main.log" 2>&1
bash "$S/run-pacman.sh" combined-1-2 > "$S/test-combined-1-2-pacman-fresh.log" 2>&1
bash "$S/run-his.sh" archlinux:latest combined-1-2 > "$S/test-combined-1-2-install-test-arch.log" 2>&1
for f in "$S"/test-combined-1-2-*.log; do echo "$(basename "$f"): $(grep -c 'permissions differ' "$f") warnings, $(grep -E '^(PASS|FAIL)' "$f")"; done
