#!/bin/bash
# run-his.sh IMAGE NEW [OLD]: osctrl's own install-test.sh in a systemd container.
# NEW and OLD are package folders under the branches folder.
set -u
S=/tmp/claude-1000/s/607395163795/scratchpad/branches
T=/home/mll/build/osctrl-upstream/deploy/cicd/package/test
img=$1; new=$2; old=${3:-}
tag=osctrl-install-test:$(echo "$img" | tr ':/' '--')
docker build -q --build-arg IMAGE="$img" -t "$tag" "$T" >/dev/null
N=osctrl-his-$(echo "$img-$new-$old" | tr ':/.' '---')
docker rm -f "$N" >/dev/null 2>&1
mkdir -p "$S/empty"; olddir=$S/empty; [ -n "$old" ] && olddir=$S/pk-$old
docker run -d --name "$N" --privileged --cgroupns=private --tmpfs /run --tmpfs /tmp \
  -v "$T:/t:ro" -v "$S/pk-$new:/new:ro" -v "$olddir:/old:ro" "$tag" >/dev/null
if [ -n "$old" ]; then docker exec "$N" bash /t/install-test.sh /new /old; else docker exec "$N" bash /t/install-test.sh /new; fi
rc=$?
docker rm -f "$N" >/dev/null
echo "rc=$rc"
exit $rc
