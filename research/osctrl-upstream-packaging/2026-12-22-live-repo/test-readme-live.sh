#!/bin/bash
# readme-single-machine's two runs on the live repository, each with its log.
set -u
T=/tmp/claude-1000/s/607395163795/scratchpad/live
for m in one-machine move; do
  N=osctrl-readme-live-$m
  docker rm -f "$N" >/dev/null 2>&1
  docker run -d --name "$N" --privileged --cgroupns=private --tmpfs /run --tmpfs /tmp -v "$T:/t:ro" archlinux:latest /usr/lib/systemd/systemd >/dev/null
  sleep 5
  docker exec -e MODE=$m "$N" bash /t/in-container-readme-live.sh > "$T/test-readme-live-$m.log" 2>&1
  docker rm -f "$N" >/dev/null
  echo "$m: $(grep -c '  ok  ' "$T/test-readme-live-$m.log") ok, $(grep -c '  NO  ' "$T/test-readme-live-$m.log") NO"
done
