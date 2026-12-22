#!/bin/bash
# run-live.sh MODE: in-container-live.sh in a throwaway archlinux systemd container.
set -u
T=/tmp/claude-1000/s/607395163795/scratchpad/live
N=osctrl-live-$1
docker rm -f "$N" >/dev/null 2>&1
docker run -d --name "$N" --privileged --cgroupns=private --tmpfs /run --tmpfs /tmp -v "$T:/t:ro" archlinux:latest /usr/lib/systemd/systemd >/dev/null
sleep 5
docker exec -e MODE="$1" "$N" bash /t/in-container-live.sh
docker rm -f "$N" >/dev/null
