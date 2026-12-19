#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Builds the C++ modules from native/ and puts them into the package (package/contents/ui/applets/<name>/native).
set -euo pipefail
cd "$(dirname "$0")/.."
for d in native/*/; do
  n=$(basename "$d"); b=$(mktemp -d)
  cmake -S "$d" -B "$b" -G "Unix Makefiles" -DCMAKE_BUILD_WITH_INSTALL_RPATH=ON -DCMAKE_INSTALL_RPATH='$ORIGIN' >/dev/null 2>&1
  cmake --build "$b" -j"$(nproc)" >/dev/null 2>&1
  rm -rf "package/contents/ui/applets/$n/native"; mkdir -p "package/contents/ui/applets/$n/native"
  cp "$b/out/$n"/* "package/contents/ui/applets/$n/native/"
  sed -i "/^prefer/d" "package/contents/ui/applets/$n/native/qmldir"
  rm -rf "$b"; echo "built: $n"
done

# Translations: po/<lang>.po -> package/contents/locale
for po in po/*.po; do
  dir=package/contents/locale/$(basename "$po" .po)/LC_MESSAGES
  mkdir -p "$dir"
  msgfmt --check -o "$dir/plasma_applet_io.github.spider.plasmatile.mo" "$po"
  echo "translated: $(basename "$po" .po)"
done
