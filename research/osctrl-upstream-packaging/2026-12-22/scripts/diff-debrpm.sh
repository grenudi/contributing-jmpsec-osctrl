#!/bin/bash
# diff-debrpm.sh BRANCH: compare the DEB and RPM packages of BRANCH with main's:
# maintainer scripts, and the file list with modes and owners.
set -u
S=/tmp/claude-1000/s/607395163795/scratchpad/branches
X=$S/x-$1; rm -rf "$X"; mkdir -p "$X"
same=0; differ=0
for b in main "$1"; do
  for f in "$S/pk-$b"/*_linux_amd64.deb "$S/pk-$b"/*_linux_all.deb; do
    p=$(basename "$f" | cut -d_ -f1); d=$X/$b/deb-$p; mkdir -p "$d/c"
    (cd "$d" && ar x "$f" && tar -xf control.tar.* -C c && rm -f c/md5sums && sed -i '/^Version:/d; /^Installed-Size:/d' c/control)
    (cd "$d" && bsdtar -tvf data.tar.* | awk '{print $1, $3, $4, $NF}') > "$d/files"; [ -s "$d/files" ] || echo "EMPTY file list $d"
  done
  for f in "$S/pk-$b"/*_linux_amd64.rpm "$S/pk-$b"/*_linux_all.rpm; do
    p=$(basename "$f" | cut -d_ -f1)
    rpm -qp --scripts "$f" > "$X/$b/rpm-$p.scripts" 2>/dev/null
    rpm -qp --qf '[%{FILEMODES:perms} %{FILEUSERNAME}/%{FILEGROUPNAME} %{FILENAMES}\n]' "$f" > "$X/$b/rpm-$p.files" 2>/dev/null
  done
done
for d in "$X/main"/deb-*; do
  p=${d##*/}
  if diff -r "$d/c" "$X/$1/$p/c" >/dev/null && diff "$d/files" "$X/$1/$p/files" >/dev/null; then same=$((same+1)); echo "same     $p (control, scripts: $(ls "$d/c" | tr '\n' ' '), files)"; else differ=$((differ+1)); echo "DIFFERS  $p"; diff -r "$d/c" "$X/$1/$p/c"; diff "$d/files" "$X/$1/$p/files"; fi
done
for f in "$X/main"/rpm-*.scripts; do
  p=$(basename "$f" .scripts)
  if diff "$f" "$X/$1/$p.scripts" >/dev/null && diff "$X/main/$p.files" "$X/$1/$p.files" >/dev/null; then same=$((same+1)); echo "same     $p (scripts: $(grep -c 'scriptlet' "$f"), files)"; else differ=$((differ+1)); echo "DIFFERS  $p"; diff "$f" "$X/$1/$p.scripts"; diff "$X/main/$p.files" "$X/$1/$p.files"; fi
done
echo "DEB+RPM packages: $same same as main, $differ differ"
