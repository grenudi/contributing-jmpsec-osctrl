#!/bin/bash
# test-branch.sh BRANCH [debian]: the tests for one branch, each with its log.
set -u
S=/tmp/claude-1000/s/607395163795/scratchpad/branches
b=$1
bash "$S/run-pacman.sh" "$b" > "$S/test-$b-pacman-fresh.log" 2>&1
bash "$S/run-pacman.sh" "$b" main > "$S/test-$b-pacman-over-main.log" 2>&1
bash "$S/run-his.sh" archlinux:latest "$b" > "$S/test-$b-install-test-arch.log" 2>&1
bash "$S/run-his.sh" archlinux:latest "$b" main > "$S/test-$b-install-test-arch-over-main.log" 2>&1
if [ "${2:-}" = debian ]; then
  bash "$S/run-his.sh" debian:12 "$b" > "$S/test-$b-install-test-debian12.log" 2>&1
fi
for f in "$S"/test-"$b"-*.log; do echo "$(basename "$f"): $(grep -E '^(PASS|FAIL)|rc=' "$f" | tail -1)"; done
