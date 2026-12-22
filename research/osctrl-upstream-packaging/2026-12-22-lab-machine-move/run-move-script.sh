#!/bin/bash
set -u
T=/tmp/claude-1000/s/607395163795/scratchpad/live
N=osctrl-move-script
docker rm -f "$N" >/dev/null 2>&1
docker run -d --name "$N" --privileged --cgroupns=private --tmpfs /run --tmpfs /tmp -v "$T:/t:ro" archlinux:latest /usr/lib/systemd/systemd >/dev/null
sleep 5
docker exec "$N" bash /t/in-container-move-script.sh
docker rm -f "$N" >/dev/null
