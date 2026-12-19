# Applied by the Deck build after the packaged session has been installed.
session=/usr/share/gamescope-session-plus/gamescope-session-plus
command -v xprop >/dev/null || dnf5 -y install /usr/bin/xprop
install -d /usr/libexec
cat > /usr/libexec/pascal-composite <<'GUARD'
#!/bin/bash
set -eu
: "${DISPLAY:?Gamescope must supply its Xwayland display}"
atom=GAMESCOPE_COMPOSITE_FORCE
force() {
    xprop -root -f "$atom" 32c -set "$atom" 1
}
# Steam can overwrite the launch flag. Sleep on X property events, not a timer.
force
LC_ALL=C stdbuf -oL xprop -root -spy -notype "$atom" |
while IFS= read -r value; do
    if [[ $value != "$atom = 1" ]]; then
        force || exit 1
    fi
done
GUARD
chmod 0755 /usr/libexec/pascal-composite

# Refuse to patch an unfamiliar launcher. Keep the existing session hooks.
python3 - "$session" <<'PY'
from pathlib import Path
import sys
path = Path(sys.argv[1])
s = path.read_text()
launch = '\n$GAMESCOPECMD &\n'
ready = '\npost_gamescope_start\n'
display = 'export DISPLAY="$response_x_display"'
if any(s.count(key) != 1 for key in (launch, display, ready)) or not s.index(launch) < s.index(display) < s.index(ready):
    raise SystemExit('Review gamescope-session-plus launch and display hooks')
s = s.replace(launch, """
pascal_composite=0
if [[ $CLIENT == steam || $CLIENT == ogui-steam ]] &&
   [[ ! -e "${XDG_CONFIG_HOME:-$HOME/.config}/pascal-allow-scanout" ]]; then
    GAMESCOPECMD+=" --force-composition"
    pascal_composite=1
fi
""" + launch)
s = s.replace(ready, ready + """
if (( pascal_composite )); then
    /usr/libexec/pascal-composite &
fi
""")
path.write_text(s)
PY
bash -n "$session"
