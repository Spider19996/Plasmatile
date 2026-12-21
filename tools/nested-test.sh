#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Starts an isolated virtual Plasma session (own D-Bus, own configuration,
# your real session is not touched) with a panel containing Plasmatile, and
# takes a screenshot. Usage: tools/nested-test.sh [seconds until screenshot]
# Result: $OUT/shot.png and $OUT/plasmashell.log (OUT defaults to /tmp/plasmatile-nested)
set -euo pipefail
OUT=${OUT:-/tmp/plasmatile-nested}; WAIT=${1:-14}
rm -rf "$OUT"; mkdir -p "$OUT/config" "$OUT/cache"
cat > "$OUT/config/plasma-org.kde.plasma.desktop-appletsrc" <<EOC
[Containments][1]
activityId=
formfactor=${FF:-2}
immutability=1
lastScreen=0
location=${LOC:-4}
plugin=org.kde.panel
wallpaperplugin=org.kde.image

[Containments][1][Applets][3]
immutability=1
plugin=io.github.spider.plasmatile

[Containments][1][General]
AppletOrder=3
EOC
# Optional: TWO=1 adds a second panel (top) with its own instance
if [[ "${TWO:-}" == 1 ]]; then
printf '\n[Containments][2]\nactivityId=\nformfactor=2\nimmutability=1\nlastScreen=0\nlocation=3\nplugin=org.kde.panel\n\n[Containments][2][Applets][4]\nimmutability=1\nplugin=io.github.spider.plasmatile\n\n[Containments][2][General]\nAppletOrder=4\n' >> "$OUT/config/plasma-org.kde.plasma.desktop-appletsrc"
fi
# Optional: ICONS=name sets the icon theme
[[ -n "${ICONS:-}" ]] && printf '[Icons]\nTheme=%s\n' "$ICONS" > "$OUT/config/kdeglobals"
# Optional: RULE=1 adds a window rule that forces a frame on every window
if [[ "${RULE:-}" == 1 ]]; then
cat > "$OUT/config/kwinrulesrc" <<EOR
[General]
count=1
rules=r1

[r1]
Description=Rahmen fuer alle Fenster
noborder=false
noborderrule=2
wmclassmatch=0
EOR
fi
# Optional: FF=3 LOC=5 (left) or LOC=6 (right) for a vertical panel
# Optional: THICK=64 sets the panel height (to test multi-row icon panels)
if [[ -n "${THICK:-}" ]]; then
printf '[PlasmaViews][Panel 1][Defaults]\nthickness=%s\n' "$THICK" > "$OUT/config/plasmashellrc"
fi
cat > "$OUT/session.sh" <<EOC
#!/usr/bin/env bash
export XDG_CONFIG_HOME=$OUT/config XDG_CACHE_HOME=$OUT/cache
echo "\$DBUS_SESSION_BUS_ADDRESS" > $OUT/bus
export QT_LOGGING_RULES="${QT_LOGGING_RULES:-qml*=true;kf.plasma*=true;org.kde.plasma*=true}"
export QML_DISABLE_DISK_CACHE=1
[ -x "\${QT_PRE:-}" ] && "\$QT_PRE" &
plasmashell --no-respawn > $OUT/plasmashell.log 2>&1 &
PSH=\$!
sleep $WAIT
[ -x "\${QT_HOOK:-}" ] && "\$QT_HOOK"
spectacle -b -n -f -o $OUT/shot.png > $OUT/spectacle.log 2>&1
sleep 1
kill \$PSH 2>/dev/null
EOC
chmod +x "$OUT/session.sh"
# Own network namespace: services the test session starts (KDE Connect) must not reach
# the network, they would take the phone away from the real session
timeout 90 unshare --user --map-current-user --net dbus-run-session -- kwin_wayland --virtual --no-lockscreen --width "${W:-1280}" --height "${H:-480}" \
  --socket plasmatile-test --exit-with-session "$OUT/session.sh" > "$OUT/kwin.log" 2>&1 || true
# Services started over D-Bus outlive the session: stop everything that uses this test configuration
left=()
bus=$(cat "$OUT/bus" 2>/dev/null || echo none)
for p in /proc/[0-9]*; do
  { tr '\0' '\n' < "$p/environ" | grep -qxF "DBUS_SESSION_BUS_ADDRESS=$bus" && left+=("${p#/proc/}"); } 2>/dev/null || true
done
[[ ${#left[@]} -gt 0 ]] && kill "${left[@]}" 2>/dev/null || true
echo "Screenshot: $OUT/shot.png"; grep -iE 'plasmatile|TypeError|ReferenceError' "$OUT/plasmashell.log" || true
