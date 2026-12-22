#!/bin/bash
# run-upgrade.sh IMAGE NEW: in-container-upgrade.sh, from osctrl's v0.7.1 release to branch NEW,
# in osctrl's install-test image for IMAGE.
set -u
S=/tmp/claude-1000/s/607395163795/scratchpad/branches
T=/home/mll/build/osctrl-upstream/deploy/cicd/package/test
img=$1; new=$2
tag=osctrl-install-test:$(echo "$img" | tr ':/' '--')
docker build -q --build-arg IMAGE="$img" -t "$tag" "$T" >/dev/null
N=osctrl-up-$(echo "$img-$new" | tr ':/.' '---')
docker rm -f "$N" >/dev/null 2>&1
docker run -d --name "$N" --privileged --cgroupns=private --tmpfs /run --tmpfs /tmp \
  -v "$S:/t:ro" -v "$S/pk-v0.7.1:/old:ro" -v "$S/pk-$new:/new:ro" "$tag" >/dev/null
docker exec "$N" bash /t/in-container-upgrade.sh
docker rm -f "$N" >/dev/null
