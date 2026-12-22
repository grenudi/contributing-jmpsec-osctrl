#!/bin/bash
# Snapshot packages of the given branches, one after the other, in the main clone.
set -u
cd /home/mll/build/osctrl-upstream || exit 1
for b in "$@"; do
  git checkout -q --detach "$b" || exit 1
  echo "$b at $(git rev-parse --short HEAD)"
  bash /tmp/claude-1000/s/607395163795/scratchpad/branches/build.sh "$b" | tail -1
done
git checkout -q --detach origin/main
