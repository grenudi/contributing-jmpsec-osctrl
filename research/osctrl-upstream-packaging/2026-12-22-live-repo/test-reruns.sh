#!/bin/bash
# The move with osctrl-arch's final README steps, and readme-single-machine's move again (its first run
# stalled downloading from packages.osctrl.net).
set -u
T=/tmp/claude-1000/s/607395163795/scratchpad/live
bash "$T/run-live.sh" move > "$T/test-live-move.log" 2>&1
echo "move (final README steps): $(grep -c '  ok  ' "$T/test-live-move.log") ok, $(grep -c '  NO  ' "$T/test-live-move.log") NO"
N=osctrl-readme-live-move
docker rm -f "$N" >/dev/null 2>&1
docker run -d --name "$N" --privileged --cgroupns=private --tmpfs /run --tmpfs /tmp -v "$T:/t:ro" archlinux:latest /usr/lib/systemd/systemd >/dev/null
sleep 5
docker exec -e MODE=move "$N" bash /t/in-container-readme-live.sh > "$T/test-readme-live-move.log" 2>&1
docker rm -f "$N" >/dev/null
echo "readme-single-machine move: $(grep -c '  ok  ' "$T/test-readme-live-move.log") ok, $(grep -c '  NO  ' "$T/test-readme-live-move.log") NO"
