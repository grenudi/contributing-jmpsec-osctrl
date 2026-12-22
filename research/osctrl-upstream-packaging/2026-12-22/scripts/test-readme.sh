#!/bin/bash
# Branch 5's two README runs, each with its log.
set -u
S=/tmp/claude-1000/s/607395163795/scratchpad/branches
for m in move one-machine; do bash "$S/run-readme.sh" "$m" > "$S/test-readme-single-machine-$m.log" 2>&1; done
grep -h "enrolled\|certificate\|NO" "$S"/test-readme-single-machine-*.log
