MODE=$1; N=osctrl-test-$MODE; T=/tmp/claude-1000/s/607395163795/scratchpad/osctrl-test; P=/tmp/claude-1000/s/607395163795/scratchpad/osctrl-art/pk
docker rm -f $N >/dev/null 2>&1
docker run -d --name $N --privileged --cgroupns=private --tmpfs /run --tmpfs /tmp -v $P:/pk:ro -v $T:/t:ro archlinux:latest /usr/lib/systemd/systemd >/dev/null
sleep 5
docker exec -e KEEP=${KEEP:-} -e MODE=$MODE $N bash /t/in-container.sh
docker rm -f $N >/dev/null
