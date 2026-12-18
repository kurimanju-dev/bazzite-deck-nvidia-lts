#!/usr/bin/env bash
set -euo pipefail
podman run --rm --network none --entrypoint /bin/bash "$1" -euo pipefail -c '
rpm -q kernel-core sddm gamescope-session-ogui-steam
command -v gamescope
command -v steam
test -s /usr/share/gamescope-session-plus/bootstrap_steam.tar.zst
test -s /usr/share/gamescope-session-plus/sessions.d/steam
test -x /usr/bin/return-to-gamemode
grep -q bazzite-deck-nvidia-lts /usr/share/ublue-os/image-info.json
kernel=$(rpm -q --qf "%{VERSION}-%{RELEASE}.%{ARCH}" kernel-core)
case "$kernel" in 6.18.*) ;; *) echo "Review new kernel $kernel"; exit 1 ;; esac
for module in nvidia nvidia_drm nvidia_modeset; do
    modinfo -k "$kernel" "$module" >/dev/null
done
modinfo -k "$kernel" -F version nvidia | grep "^580[.]"
modinfo -k "$kernel" -F license nvidia | grep -Fx NVIDIA
for d in /usr/lib /usr/lib64; do
    find "$d/" -name "libGLX_nvidia.so.580.*" -print -quit | grep .
done
'
