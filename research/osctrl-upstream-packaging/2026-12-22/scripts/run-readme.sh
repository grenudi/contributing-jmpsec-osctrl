#!/bin/bash
# run-readme.sh MODE: in-container-readme.sh in a throwaway archlinux systemd container.
set -u
S=/tmp/claude-1000/s/607395163795/scratchpad/branches
N=osctrl-readme-$1
docker rm -f "$N" >/dev/null 2>&1
docker run -d --name "$N" --privileged --cgroupns=private --tmpfs /run --tmpfs /tmp \
  -v "$S/pk-main:/pk:ro" -v "$S:/t:ro" archlinux:latest /usr/lib/systemd/systemd >/dev/null
sleep 5
docker exec -e MODE="$1" "$N" bash /t/in-container-readme.sh
docker rm -f "$N" >/dev/null
