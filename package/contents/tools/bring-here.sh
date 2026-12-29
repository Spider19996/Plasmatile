#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# For a few seconds, bring the windows of a program to the monitor under the pointer and to the current
# virtual desktop. Programs that run only once show their window where it was before, so KWin has to move it.
# If a window of the program is already open there, close it instead and exit with 3.
# Usage: bring-here.sh <name of the menu entry> [process id]
name=$1
case $name in ''|*[!A-Za-z0-9._\ -]*) exit 1 ;; esac
case $2 in *[!0-9]*|'') pid=-1 ;; *) pid=$2 ;; esac
plugin=plasmatile-bring-here-$$
file=$(mktemp "${XDG_RUNTIME_DIR:-/tmp}/$plugin.XXXXXX") || exit 1

cat > "$file" <<JS
const name = "$name".toLowerCase(), pid = $pid;
const screen = workspace.screenAt(workspace.cursorPos);
const ours = w => w.normalWindow && (w.pid === pid || String(w.desktopFileName).toLowerCase() === name
    || String(w.resourceClass).toLowerCase() === name);
function bring(w) {
    if (!ours(w)) return;
    if (screen && w.output !== screen) workspace.sendClientToScreen(w, screen);
    if (!w.onAllDesktops) w.desktops = [workspace.currentDesktop];
    workspace.activeWindow = w;
}
const onDesktop = w => w.onAllDesktops || w.desktops.indexOf(workspace.currentDesktop) >= 0;
const overlap = (a, b) => a.x < b.x + b.width && b.x < a.x + a.width && a.y < b.y + b.height && b.y < a.y + a.height;
// open = to be seen here: a covered window is raised by the click instead of being closed
const stack = workspace.stackingOrder;
const open = stack.filter((w, i) => ours(w) && w.output === screen && !w.minimized && onDesktop(w)
    && !stack.slice(i + 1).some(o => !ours(o) && o.normalWindow && !o.minimized && onDesktop(o)
        && overlap(w.frameGeometry, o.frameGeometry)));
if (open.length) {
    open.forEach(w => w.closeWindow());
    // unloading itself tells the shell script not to start the program again
    callDBus("org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "unloadScript", "$plugin");
} else {
    workspace.windowList().forEach(bring);
    workspace.windowAdded.connect(bring);
}
JS

kwin() { busctl --user call org.kde.KWin /Scripting org.kde.kwin.Scripting "$@" >/dev/null 2>&1; }
kwin loadScript ss "$file" "$plugin" && kwin start
sleep 0.3   # the script runs on its own
if busctl --user call org.kde.KWin /Scripting org.kde.kwin.Scripting isScriptLoaded s "$plugin" 2>/dev/null | grep -q false; then
    rm -f "$file"
    exit 3
fi
# unload later without keeping the caller waiting
(sleep 10; kwin unloadScript s "$plugin"; rm -f "$file") >/dev/null 2>&1 &
exit 0
