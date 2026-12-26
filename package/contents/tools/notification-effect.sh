#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Lets notification popups use the window effects that are installed for KWin (the ones built like Burn-My-Windows).
# Those skip notifications, so an adapted copy named plasmatile_<effect> is made for them; the original stays as it is.
#   list             installed effects that fit, one per line: id <tab> name <tab> duration in ms
#                    <tab> 1 if it brings settings
#                    (makes the copies of all of them: KWin remembers its list of effects for a minute, so
#                    they must be there before the first one is tried)
#   kde              popups as set in KDE
#   own              Plasmatile moves the popups itself: no effect of KWin may slide over it
#   use <id> <ms> [<key>=<value>...]
#                    popups come and go with this effect
#   options <id>     the settings the effect brings, read from its own form, one per line: text | label of the row | row |
#                    key | kind of field | minimum | maximum | step | decimals | transparency | default | value
#   set <id> <key>=<value>...
#                    change them
#   clean [<id>...]  delete the copies of all other effects
set -u
data=${XDG_DATA_HOME:-$HOME/.local/share}
mine=$data/kwin/effects
rc=${XDG_CONFIG_HOME:-$HOME/.config}/kwinrc
recipe=1   # raise when the changes made to the copies change

get() { kreadconfig6 --file kwinrc --group Plugins --key "$@"; }
set_() { kwriteconfig6 --file kwinrc --group Plugins --key "$@"; }
kwin() { busctl --user call org.kde.KWin /Effects org.kde.kwin.Effects "$1" s "$2" 2>/dev/null; }

# folders of all installed effects that can be adapted
sources() {
    printf '%s\n' "$data" "${XDG_DATA_DIRS:-/usr/local/share:/usr/share}" | tr ':' '\n' | while read -r base; do
        for dir in "$base"/kwin/effects/* "$base"/kwin-wayland/effects/* "$base"/kwin-x11/effects/*; do
            js=$dir/contents/code/main.js
            case ${dir##*/} in plasmatile_* | *[!A-Za-z0-9_.-]*) continue ;; esac
            [ -f "$js" ] && grep -q 'static shouldAnimateWindow(window) {' "$js" && grep -q '^ *setupForcedRoles(window) {' "$js" \
                && echo "$dir"
        done
    done
}

sliding_off() {
    [ "$(get slidingnotificationsEnabled --default true)" = true ] || return 0
    set_ slidingnotificationsEnabled false
    set_ plasmatileSlidingOff true   # so that it is only switched back on if it was us
    kwin unloadEffect slidingnotifications
}
sliding_back() {
    [ "$(get plasmatileSlidingOff)" = true ] || return 0
    set_ slidingnotificationsEnabled --delete x
    set_ plasmatileSlidingOff --delete x
    kwin loadEffect slidingnotifications
}
effect_off() {
    active=$(get plasmatileEffect)
    [ -n "$active" ] && [ "$active" != "${1:-}" ] || return 0
    kwin unloadEffect "plasmatile_$active"
    set_ "plasmatile_${active}Enabled" --delete x
    set_ plasmatileEffect --delete x
}

loaded() { kwin isEffectLoaded "$1" | grep -q true; }

# (re)makes the copy if it is missing or the original has changed
adapt() {
    src=$(sources | grep "/$1\$" | head -n 1)
    copy=$mine/plasmatile_$1
    [ -n "$src" ] || { [ -d "$copy" ]; return; }   # original removed: go on with the copy
    sum="$recipe $(cat "$src/metadata.json" "$src/contents/code/main.js" "$src"/contents/shaders/* 2>/dev/null | cksum)"
    [ "$(cat "$copy/.source" 2>/dev/null)" = "$sum" ] && return 0
    kwin unloadEffect "plasmatile_$1"
    rm -rf "$copy"
    mkdir -p "$mine" && cp -rL "$src" "$copy" && chmod -R u+w "$copy" || return 1
    # only notifications, not the screen for choosing their place; no blur in the shape of the popup before it is there;
    # the exact duration. Nothing else, so that new versions of the effects keep fitting
    sed -i -e "s/static shouldAnimateWindow(window) {/&\n    return (window.notification || window.criticalNotification) \&\& window.caption != 'plasmatile-place';/" \
        -e 's/^ *setupForcedRoles(window) {/&\n    return;/' \
        -e "s/animationTime(\(effect.readConfig('Duration', [0-9]*)\))/\1/" "$copy/contents/code/main.js"
    # own name, and not in the group of effects of which only one can be on
    sed -i -e "s/\"$1\"/\"plasmatile_$1\"/g" -e 's/^\( *"Name\(\[[^]]*\]\)\{0,1\}": "[^"]*\)"/\1 (Plasmatile)"/' \
        -e 's/"X-KWin-Exclusive-Category"/"X-Plasmatile-Original-Category"/' \
        -e 's/"EnabledByDefault": true/"EnabledByDefault": false/' "$copy/metadata.json"
    # start with the settings of the original
    if [ -f "$rc" ] && ! grep -qF "[Effect-plasmatile_$1]" "$rc"; then
        awk -v g="[Effect-$1]" '/^\[/ { on = $0 == g; next } on && /=/' "$rc" | while IFS='=' read -r key value; do
            kwriteconfig6 --file kwinrc --group "Effect-plasmatile_$1" --key "$key" -- "$value"
        done
    fi
    echo "$sum" > "$copy/.source"
}

tags() { tr '\n\t|' '   ' < "$1" | sed 's/</\n</g'; echo; }

# write <anything> <id> <key>=<value>...: settings of the copy of an effect
write() {
    group=Effect-plasmatile_$2
    shift 2
    for pair; do
        case $pair in [A-Za-z0-9_]*=*) ;; *) continue ;; esac
        kwriteconfig6 --file kwinrc --group "$group" --key "${pair%%=*}" -- "${pair#*=}"
    done
}

if command -v flock > /dev/null; then
    exec 9> "${XDG_RUNTIME_DIR:-/tmp}/plasmatile-effect.lock" && flock 9
fi
case ${1:-} in
list)
    sources | while read -r dir; do
        id=${dir##*/}
        adapt "$id" > /dev/null || continue
        name=$(sed -n 's/.*"Name": *"\([^"]*\)".*/\1/p' "$dir/metadata.json" | head -n 1)
        settings=0
        grep -q '"kcfg_' "$dir/contents/ui/config.ui" 2> /dev/null && settings=1
        printf '%s\t%s\t%s\t%s\n' "$id" "${name:-$id}" \
            "$(kreadconfig6 --file kwinrc --group "Effect-$id" --key Duration --default 1000)" $settings
    done | sort -u -t "$(printf '\t')" -k 1,1
    ;;
kde)
    effect_off
    sliding_back
    ;;
own)
    effect_off
    sliding_off
    ;;
use)
    case $2 in *[!A-Za-z0-9_.-]* | '') exit 1 ;; esac
    sliding_off
    effect_off "$2"
    adapt "$2" || exit 1
    kwriteconfig6 --file kwinrc --group "Effect-plasmatile_$2" --key Duration "$3"
    write "$@"
    set_ plasmatileEffect "$2"
    set_ "plasmatile_$2Enabled" true
    # a copy KWin does not know yet: try again until its list is renewed, unless something else was chosen meanwhile
    tries=0
    while ! loaded "plasmatile_$2" && ! kwin loadEffect "plasmatile_$2" | grep -q true; do
        tries=$((tries + 1))
        [ $tries -le 35 ] || exit 1
        flock -u 9; sleep 2; flock 9
        [ "$(get plasmatileEffect)" = "$2" ] || exit 1
    done
    kwin reconfigureEffect "plasmatile_$2"   # KWin reads the duration again
    ;;
options)
    case $2 in *[!A-Za-z0-9_.-]* | '') exit 1 ;; esac
    adapt "$2" || exit 1
    copy=$mine/plasmatile_$2
    domain=$(sed -n 's/.*"X-KWin-Config-TranslationDomain": *"\([^"]*\)".*/\1/p' "$copy/metadata.json")
    # one tag per line, then one line per field of the form; fields of a kind Plasmatile cannot show are left out
    { tags "$copy/contents/config/main.xml"; tags "$copy/contents/ui/config.ui"; } | awk '
        function attr(name) { return match($0, name "=\"[^\"]*\"") ? substr($0, RSTART + length(name) + 2, RLENGTH - length(name) - 3) : "" }
        function flush() {
            if (class == "QLabel") label[row] = p["text"]
            else if (key != "" && key != "Duration" && class ~ /^(QSpinBox|QDoubleSpinBox|QCheckBox|KColorButton)$/)
                field[++n] = row "|" key "|" class "|" p["minimum"] "|" p["maximum"] "|" p["singleStep"] "|" p["decimals"] "|" p["alphaChannelEnabled"] "|" def[key] "|" p["text"]
            class = key = prop = ""; split("", p)
        }
        /^<entry / { entry = attr("name") }
        /^<default/ { v = $0; sub(/^[^>]*>/, "", v); gsub(/^ +| +$/, "", v); def[entry] = v }
        /^<item row=/ { flush(); row = attr("row") }
        /^<widget / { flush(); class = attr("class"); key = attr("name"); if (!sub(/^kcfg_/, "", key)) key = "" }
        /^<property / { prop = attr("name"); next }
        /^<(string|number|double|bool)[ >]/ && prop != "" { v = $0; sub(/^[^>]*>/, "", v); gsub(/^ +| +$/, "", v); p[prop] = v; prop = "" }
        END { flush(); for (i = 1; i <= n; i++) { split(field[i], f, "|"); print field[i] "|" label[f[1]] } }' \
    | sort -s -n -t '|' -k 1,1 | while IFS='|' read -r row key class min max step decimals alpha default text label; do
        value=$(kreadconfig6 --file kwinrc --group "Effect-plasmatile_$2" --key "$key" --default "$default")
        for word in "$text" "$label"; do
            [ -n "$word" ] && command -v gettext > /dev/null && word=$(TEXTDOMAINDIR=$copy/contents/locale gettext "${domain:-none}" "$word")
            printf '%s|' "$word"
        done
        echo "$row|$key|$class|$min|$max|$step|$decimals|$alpha|$default|$value"
    done
    ;;
set)
    case $2 in *[!A-Za-z0-9_.-]* | '') exit 1 ;; esac
    write "$@"
    kwin reconfigureEffect "plasmatile_$2"
    ;;
clean)
    shift
    for copy in "$mine"/plasmatile_*; do
        [ -f "$copy/.source" ] || continue
        case " $* " in *" ${copy##*/plasmatile_} "*) ;; *) rm -rf "$copy" ;; esac
    done
    ;;
esac
