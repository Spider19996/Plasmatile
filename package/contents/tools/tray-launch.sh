#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Start the program behind a tray icon anew, like from the application menu.
# Usage: tray-launch.sh <D-Bus service of the icon> <id of the icon>
# Exits with 1 if no menu entry belongs to the icon (the caller then activates the icon as usual).
svc=$1 id=$2
here=$(dirname "$0")
pid=$(busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus \
    GetConnectionUnixProcessID s "$svc" 2>/dev/null | awk '{print $2}')

# the systemd unit of the process names the menu entry it was started from, also for Flatpaks and AppImages
unit= exe=
if [ -n "$pid" ]; then
    unit=$(sed -n 's/^0::.*\///p' "/proc/$pid/cgroup" 2>/dev/null)
    case $unit in
        app-*.service) unit=${unit%.service}; unit=${unit%@*} ;;
        app-*.scope) unit=${unit%.scope}; unit=${unit%-*} ;;
        *) unit= ;;
    esac
    unit=$(printf '%s' "${unit#app-}" | sed 's/\\x2d/-/g')
    exe=$(basename "$(readlink "/proc/$pid/exe" 2>/dev/null)")
fi

dirs="${XDG_DATA_HOME:-$HOME/.local/share}:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
dirs="$dirs:$HOME/.local/share/flatpak/exports/share:/var/lib/flatpak/exports/share"

for name in "$unit" "${unit#flatpak-}" "${unit#KDE-}" "${unit#gnome-}" "$id" "$exe"; do
    case $name in ''|-*|*[!A-Za-z0-9._\ -]*) continue ;; esac
    IFS=:
    for dir in $dirs; do
        file=$dir/applications/$name.desktop
        [ -f "$file" ] || continue
        unset IFS
        # hidden entries (helpers, portals) are not programs one opens
        grep -q '^NoDisplay=true' "$file" && break
        sh "$here/bring-here.sh" "$name" "$pid"
        [ $? = 3 ] && exit 0      # its window was open and is closed now
        kstart --application "$name" >/dev/null 2>&1 && exit 0
        exit 1
    done
    unset IFS
done
exit 1
