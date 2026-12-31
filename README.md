# Plasmatile

A replacement for the KDE Plasma 6 system tray that works like the Android notification shade: quick-setting tiles, sliders and notifications in one popup.

The user interface follows the system language: English by default, German included. Translations live in `po/` (copy `po/de.po` for a new language).

![The Plasmatile popup: volume, media controls, tiles and icons](docs/screenshot.png)

## Features

- Every element can be an icon in the panel, an icon in the popup, a tile or a full section
- No back buttons: the popup button leads from a single view back to the overview
- Rearrange everything by drag and drop (right-click → *Anordnung entsperren*)
- Volume, brightness and night light, networks, Bluetooth, media player, notifications, clipboard, devices, power options, clock and calendar
- Notification popups can appear anywhere, not only in the corners and edge centres KDE offers: *right-click → Position of the notifications …* shows a sample popup on the screen. Drag it to any place or click one of 25 fixed points (corners, centres and the points halfway between them; arrow keys work too), then *Apply*. Further popups stack downwards from the upper half and the middle, upwards from the lower half. *Position as set in KDE* (the default) switches it off again. With several monitors each has its own position and animation (choose the monitor on the same screen); while a fullscreen window covers the primary monitor, popups move to a free one and use its position. The same screen sets the animation: as set in KDE, fade only, *Slide* (*Direction and speed* folds out the side it comes from and how it moves: slowing down, speeding up, steady, overshooting, springy or bouncing) or one of the window animations of KWin, which KDE does not offer for notifications: Scale, Tilt (KWin's Glide), Sheet, Squash, Magic lamp and Fall apart. Scale is an adapted copy of KWin's own effect; Tilt, Sheet, Magic lamp and Fall apart are compiled into KWin, so Plasmatile brings versions for notifications made from KWin's code, and Squash, which KWin only has for minimizing, is written anew. All take 0.1 to 5 seconds, with a preview that also runs through the display time until the popup disappears. Installed KWin effects built like [Burn-My-Windows](https://github.com/Schneegans/Burn-My-Windows) (Pixel Wipe, Fire, Hexagon, TV, …) are offered there too: Plasmatile makes a copy that only animates notifications, renews it when the original is updated and leaves the original alone. *Effect settings* folds out the settings the effect brings (pixel size, colours, …), and every change is shown in the preview at once; they only apply to notifications. The display time KDE uses for popups can be set there as well (for all monitors). It only starts once a popup has arrived, and it leaves the way it came. Any choice other than KDE's switches KWin's *Sliding notifications* effect off, which would slide over it; *As set in KDE* switches it back on (do that before removing Plasmatile)
- Audio devices can be hidden and sorted: unlock the arrangement, open the volume section with its settings button, then use the arrows next to each device
- The clock lights up in the accent colour while the popup is open, and the clicked part (time or date) pulses once when the popup opens
- Icons in the panel light up softly under the pointer, like the clock
- *Minimize windows* and *Peek at desktop* can be a thin line in the panel instead of an icon, like at the end of the Windows taskbar (unlocked: select the icon → *Thin line instead of the icon*). It is always faintly visible, reacts to the pointer and has the accent colour while the windows are minimized. *Style of the line* offers four looks in the colours of the colour scheme: glowing bar (default), plain line with a soft light, line with a frame, and a bar at the panel edge like those of the task manager
- Clock in the panel: time and date light up under the pointer and have their own actions for *left click* and *press and hold*. Default: click on the time = popup, click on the date = calendar, hold the time = timer, hold the date = minimize/restore windows. Over 30 other actions (notifications, overview, screenshot, mute, lock, own tiles, …) can be chosen in the settings of the clock. How long you have to hold is adjustable there too (default 0.4 s). Right click is the normal widget menu
- The clock can be digital, analog as a small icon, or analog with a large rectangular or octagonal dial (with or without a frame) that uses the full height of the panel (vertical panel: the full width) and carries weekday and date inside, where they move out of the way of the hour and minute hands; the date can also stand upright to the left or right of the dial, and be shown in bold (settings of the clock → *Appearance*; shape, frame, seconds and date can be combined freely)
- Unlocked, the settings of icons, own tiles and icon appearance open in a column beside the overview; the popup gets wider for it, never larger than the screen without its panels, and scrolls if needed
- All settings of clock and calendar (look, clicks, week numbers, events, time zones) are in one place, in the tabs *Appearance* and *Behavior*: unlock the arrangement and select *Uhr / Datum* (*Clock / Date*)
- While a timer is running the clock turns into the countdown on all panels, with the time below (can be switched off in the same place)
- The open button can be hidden while the clock is in the panel and one of its actions opens the popup: unlock the arrangement and drag it to *Hidden* (or *In the popup*); drag it back into *In the panel* to get it again
- Unlocked, the *New icons* marker (+) in the panel zone can be dragged: programs that were never seen before appear in the panel next to it. Tap the marker to choose whether they appear to its left (default) or right (at the end if there is no neighbour)
- The Claude icon can be coloured in Claude orange (unlocked: select the icon → *Claude orange*)
- Own tiles that run a command (unlock the arrangement → *Edit own tiles*); per tile: output (none, terminal, popup, notification), run as root, success mark, repeat every 10 s to 1 h with the last line on the tile
- Timer tile: freely set, shows the remaining time, ends with a notification that stays until acknowledged, ringing can be switched off
- Options → *Numbers* (below, on, above the icons, or alternately below and above): battery and Claude usage (shown as 31/81 %) get their own room outside the icons (except with *on*), which become smaller for it
- Screen sharing in the joint icon is always there: white while nothing is shared, red during a share
- Microphone, camera and screen sharing can be joined into one icon by dragging them onto each other in the icon zones (unlocked); to separate a part again select the joint icon and use *Separate: …*
- Logitech headset (g733-tray): the battery level from its menu is shown on the icon. Without a value (headset off) "OFF" is written below the icon, if numbers are shown below the icons
- Otter Packages: with numbers below the icons, the number of available updates is written below its icon, a tick if there are none (taken from the tray icon, no extra check)
- Vesktop: with numbers below the icons, unread mentions and messages are written below its icon (needs a Plasma taskbar; no polling)
- Steam: download progress in percent, otherwise the number of pending updates, below its icon. Needs [Millennium](https://steambrew.app) and the plugin: unpack `plasmatile-downloads-…-millennium.zip` from the release into `~/.local/share/millennium/plugins/` (from a checkout: `ln -s "$PWD/steam-plugin" ~/.local/share/millennium/plugins/plasmatile-downloads`), enable it in Steam under Millennium → Plugins and restart Steam. Plasmatile checks whether the plugin is installed and enabled and says so in the settings of the Steam icon if not
- The numbers of Otter, Vesktop, Steam, headset and phone can each be switched off in the settings of the icon. Vesktop and Steam can optionally show a 0 when there is nothing (off by default)
- KDE Connect: phone battery (also on the icon), ring, send files, commands (needs KDE Connect)
- Self-check (on by default): records when Plasma freezes, when Plasmatile rebuilds or runs commands unusually often or a command is slow, and Plasma's processor load. Results, recent Plasmatile errors and the off switch are only in *right-click → Configure Plasmatile → Self-check* (German: *Diagnose*). The log there can be selected, copied and cleared. Stored locally in `~/.local/state/plasmatile/`
- Backup: *right-click → Configure Plasmatile → Backup* (German: *Sicherung*) saves all settings in a file and restores them, including own tiles and the settings of the notification animations. Before anything is replaced it shows the date of the backup and the commands its own tiles run; a restore can be undone while the page is open. Pictures used as icons are not included, only their location
- Tray icons of your applications, including their context menus
- Optionally a left click on such an icon starts the program anew, like from the application menu, instead of showing and hiding its window (unlocked popup → *Left click opens the program anew*, for all programs; off by default; single icons can be left out in their options). The window comes to the monitor you click on and to the current virtual desktop; a second click closes it again (a window hidden behind others is raised first). Programs without a menu entry are activated as before; one that allows several instances gets a second one
- Tray programs seen once stay in the arrangement (visible in the options while they are not running, removable with *Forget*)
- Network, Bluetooth and quota popups are only as high as their list needs
- Icons marked "only when needed" leave the panel while there is nothing to see (for Otter Packages, updates that apt holds back do not count). The option is only offered where it does something: for modules that can be idle, and for programs that have been idle at least once
- Microphone and camera icons are tinted while in use; a left click mutes the microphone (red while muted), hovering lists the recording programs
- Claude desktop app: 5-hour and weekly plan usage on its tray icon, yellow from 70 %, red from 90 %, each value on its own (can be switched off). Values are current every minute if the Claude CLI is installed and signed in (`curl -fsSL https://claude.ai/install.sh | bash`, then `claude auth login`); without it they come from the app, which renews them every 15 minutes
- Optional monochrome icons, several icon rows, horizontal and vertical panels
- One shared configuration for all panels, optionally mirrored on top panels
- Before *Same settings for all panels* replaces differing settings of other panels, it asks and saves a backup of every panel in `Documents/plasmatile-backups` (restore it on the *Backup* page; switch sharing off first to restore a single panel)
- Optional fully transparent panel without background, blur and shadow, for every panel that contains Plasmatile (unlocked popup → *General* at the top); auto-hiding and dodging panels can keep their background while they lie over a window; optionally the task manager on it keeps only the line at each window, without the background (the whole frame still shows under the pointer), on the desktop side as usual
- The line at each window of the task manager can sit on the side of the screen edge instead, on transparent and on normal panels
- Optional outline around the panel (in the accent color of the KDE theme by default; another theme color (such as the grey line at programs without focus), a preset or an own color with opacity, also picked from the screen, can be chosen; 1 to 8 px thick. The line grows outwards and covers nothing: a panel lying on the screen edge gets thicker by it, and a shorter one also longer at its free ends; there is no line on a side docked to the screen edge), instead of or together with the transparency, on every panel that contains Plasmatile: only on the sides that do not lie on the screen edge, so a floating panel gets it all around and a panel over the full width just one line towards the desktop
- *Plasmatile Clear Panel*, a second, invisible widget for panels without Plasmatile: it shows nothing (only an icon in edit mode) and just makes its panel transparent or outlines it in the same way. If there is a Plasmatile on the same monitor, its settings for the panel apply, live (including *off*); otherwise, or with that switched off in its settings, the widget's own ones

## Requirements

- KDE Plasma 6.7 (it uses private Plasma QML modules, so other versions may break)
- A Wayland session; X11 is not supported
- To build the C++ modules: CMake, a C++ compiler, extra-cmake-modules and the development packages for Qt 6 (Quick, DBus, Wayland client), KF6 (CoreAddons, I18n, Solid, Service, KIO, JobWidgets, Notifications, WindowSystem, Config, GlobalAccel), Plasma, KSysGuard, libnotificationmanager and Wayland

## Install

Download the `.plasmoid` file from the [latest release](https://github.com/Spider19996/Plasmatile/releases/latest) and install it:

```bash
kpackagetool6 -t Plasma/Applet -i plasmatile-*.plasmoid
```

Or in Plasma: *Add Widgets → Get New → Install widget from local file*. The release contains compiled modules for x86_64 and the Qt version named in its notes; on other systems build from source. A new version number on `main` creates the release automatically.

### From source

```bash
git clone https://github.com/Spider19996/Plasmatile.git
cd Plasmatile
tools/build-native.sh
cp icons/plasmatile.svg ~/.local/share/icons/hicolor/scalable/apps/
kpackagetool6 -t Plasma/Applet -i package
```

Optional, the invisible widget that makes other panels transparent:

```bash
kpackagetool6 -t Plasma/Applet -i clearpanel
```

Then add **Plasmatile** to a panel and remove the original system tray. To update, run the same commands with `-u` instead of `-i` and restart the shell:

```bash
systemctl --user restart plasma-plasmashell.service
```

## Development

```bash
tools/nested-test.sh  # isolated virtual Plasma session with a screenshot
```

| Folder | Content |
|---|---|
| `package/` | the plasmoid |
| `clearpanel/` | the invisible widget for transparent panels without Plasmatile |
| `native/` | C++ modules |
| `po/` | translations |
| `tools/` | build and test scripts |

## License and credits

Plasmatile's own code is GPL-3.0-or-later (see [LICENSE](LICENSE)).

Large parts of the popups are adapted from [KDE](https://kde.org) Plasma 6.7.4 applets (plasma-workspace, plasma-desktop, plasma-nm, plasma-pa, bluedevil, powerdevil, print-manager, kdeplasma-addons). Those files keep their original copyright and license headers (GPL, LGPL and others); adapted files are marked *Modified for Plasmatile*. Some of them are GPL-2.0-only OR GPL-3.0-only, so the combined work is distributed under the GPL version 3. License texts are in [LICENSES](LICENSES).

Animations of the notification popups:

- *Tilt*, *Sheet*, *Fall apart* and *Magic lamp* are ported from the effects Glide, Sheet, Fall Apart and Magic Lamp of [KWin](https://invent.kde.org/plasma/kwin) 6.7.4 (GPL-2.0-or-later) by Philip Falkner, Martin Gräßlin, Alexandre Pereira, Vlad Zahorodnii and Lubos Lunak; Magic Lamp is based on the minimize animation by Rivo Laks. The files are in `package/contents/effects`.
- *Scale* is KWin's own effect by Vlad Zahorodnii (GPL-2.0-or-later). *Squash* follows the look of KWin's effect of that name, by Rivo Laks and Vlad Zahorodnii.
- [Burn-My-Windows](https://github.com/Schneegans/Burn-My-Windows) (GPL-3.0-or-later) is by Simon Schneegans and contributors. Scale and the Burn-My-Windows effects are not part of Plasmatile: the adapted copies are made on your computer from what is installed there.

Plasmatile is an independent project and is not affiliated with or endorsed by KDE.
