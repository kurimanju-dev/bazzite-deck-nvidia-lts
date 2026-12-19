#!/usr/bin/env bash
set -euo pipefail
podman run --rm --network none --entrypoint /bin/bash "$1" -euo pipefail -c '
rpm -q kernel-core sddm gamescope-session-ogui-steam
command -v gamescope
command -v steam
session=/usr/share/gamescope-session-plus/gamescope-session-plus
guard=/usr/libexec/pascal-composite
test -x "$guard"
bash -n "$guard"
bash -n "$session"
grep -Fq -- "--force-composition" "$session"
grep -Fq "$guard &" "$session"
# Exercise the real X11 property path, including a simulated Steam reset.
export DISPLAY=:81
__EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json LIBGL_ALWAYS_SOFTWARE=1 Xvfb "$DISPLAY" -extension GLX -noreset -nolisten tcp -screen 0 640x480x24 &
server=$!
trap "kill $server 2>/dev/null || true" EXIT
atom=GAMESCOPE_COMPOSITE_FORCE
for i in {1..50}; do
    xprop -root -f "$atom" 32c -set "$atom" 0 2>/dev/null && break
    sleep 0.1
done
"$guard" &
watcher=$!
for i in 1 2; do
    if [[ $i == 2 ]]; then
        sleep 0.5
        xprop -root -f "$atom" 32c -set "$atom" 0
    fi
    for attempt in {1..50}; do
        xprop -root -notype "$atom" | grep -Fxq "$atom = 1" && break
        sleep 0.1
    done
    kill -0 "$watcher"
    xprop -root -notype "$atom" | grep -Fx "$atom = 1"
done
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
