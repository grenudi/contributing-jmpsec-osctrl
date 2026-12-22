#!/bin/bash
# Branch 2's tests, and branch 1's upgrade test over main again (its first run mounted no old packages).
set -u
S=/tmp/claude-1000/s/607395163795/scratchpad/branches
bash "$S/test-branch.sh" arch-config-dir-mode
bash "$S/run-his.sh" archlinux:latest arch-sysusers-tmpfiles main > "$S/test-arch-sysusers-tmpfiles-install-test-arch-over-main.log" 2>&1
echo "test-arch-sysusers-tmpfiles-install-test-arch-over-main.log: $(tail -1 "$S/test-arch-sysusers-tmpfiles-install-test-arch-over-main.log")"
