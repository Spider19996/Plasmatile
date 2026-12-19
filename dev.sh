#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Development mode with hot reload (no plasmashell or panel restart).
#
# 1. Run ./dev.sh (installs the package and creates /tmp/plasmatile-stamp)
# 2. Add Plasmatile to the panel again ONCE (after changes to main.qml)
# 3. From then on: save a file -> dev.sh reinstalls, copies all QML files into a
# fresh folder ui/dev-<stamp>/ and writes the stamp -> main.qml loads Shell.qml
# from there, which guarantees that ALL files (lazily loaded ones too) are re-read.
#
# Changes to main.qml, metadata.json and config/main.xml still need a shell restart.
set -euo pipefail
cd "$(dirname "$0")"
STAMP=/tmp/plasmatile-stamp
snapshot() { find package -type f -printf '%T@ %p\n' | sort | md5sum | cut -d' ' -f1; }
install() {
  mkdir -p "$HOME/.local/share/icons/hicolor/scalable/apps" && cp icons/plasmatile.svg "$HOME/.local/share/icons/hicolor/scalable/apps/plasmatile.svg"
  kpackagetool6 -t Plasma/Applet -u package >/dev/null 2>&1 || kpackagetool6 -t Plasma/Applet -i package >/dev/null
}
# Fresh copy under a new path: bypasses the QML component cache of the running shell
fresh_copy() {
  local ui="$HOME/.local/share/plasma/plasmoids/io.github.spider.plasmatile/contents/ui" dir="dev-$1"
  rm -rf "$ui"/dev-*
  mkdir -p "$ui/$dir"
  (cd package/contents/ui && find . -type f ! -name main.qml ! -path './dev-*' ! -path '*/native/*' -exec cp --parents {} "$ui/$dir/" \;)
  # Do not copy the C++ modules, import them from their original path (a plugin may only be loaded once)
  python3 tools/devfix.py "$ui" "$ui/$dir"
}
trap 'rm -f "$STAMP"; echo; echo "Dev mode stopped."; exit 0' INT TERM

install
S0=$(snapshot); fresh_copy "$S0"
echo "$S0" > "$STAMP"
echo "Dev mode active, watching package/ (Ctrl+C to stop)"
last=$(snapshot)
while sleep 0.4; do
  cur=$(snapshot)
  if [[ "$cur" != "$last" ]]; then
    last=$cur
    install
    fresh_copy "$cur"
    echo "$cur" > "$STAMP"
    echo "$(date +%T) reloaded"
  fi
done
