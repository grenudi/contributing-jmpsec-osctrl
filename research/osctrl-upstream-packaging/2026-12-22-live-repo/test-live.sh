#!/bin/bash
# Both live-repository runs, each with its log.
set -u
T=/tmp/claude-1000/s/607395163795/scratchpad/live
for m in fresh move; do bash "$T/run-live.sh" $m > "$T/test-live-$m.log" 2>&1; echo "$m: $(grep -c '  ok  ' "$T/test-live-$m.log") ok, $(grep -c '  NO  ' "$T/test-live-$m.log") NO"; done
