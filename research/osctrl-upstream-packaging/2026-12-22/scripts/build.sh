#!/bin/bash
# build.sh NAME: snapshot packages of the current checkout into pk-NAME
set -u
S=/tmp/claude-1000/s/607395163795/scratchpad/branches
cd /home/mll/build/osctrl-upstream || exit 1
DOCKER_HUB_ORG=local ~/go/bin/goreleaser release --snapshot --clean --skip=docker,sign,publish,validate > "$S/build-$1.log" 2>&1
rc=$?
echo "rc=$rc" >> "$S/build-$1.log"
rm -rf "$S/pk-$1"; mkdir -p "$S/pk-$1"
cp dist/*.deb dist/*.pkg.tar.zst dist/*.rpm "$S/pk-$1/"
ls "$S/pk-$1"
exit $rc
