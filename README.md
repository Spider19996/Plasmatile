# Plasmatile

A replacement for the KDE Plasma 6 system tray that works like the Android notification shade: quick-setting tiles, sliders and notifications in one popup.

The user interface follows the system language: English by default, German included. Translations live in `po/` (copy `po/de.po` for a new language).

![The Plasmatile popup: volume, media controls, tiles and icons](docs/screenshot.png)

## Features

- Every element can be an icon in the panel, an icon in the popup, a tile or a full section
- No back buttons: the popup button leads from a single view back to the overview
- Rearrange everything by drag and drop (right-click → *Anordnung entsperren*)
- Volume, brightness and night light, networks, Bluetooth, media player, notifications, clipboard, devices, power options, clock and calendar
- Audio devices can be hidden and sorted: unlock the arrangement, open the volume section with its settings button, then use the arrows next to each device
- The clock lights up in the accent colour and pulses once while the popup is open
- Clock in the panel: left click opens the calendar (only when the open button is hidden: the popup instead), right click is the normal widget menu
- The open button can be hidden while the clock is in the panel: unlock the arrangement and drag it to *Hidden* (or *In the popup*); drag it back into *In the panel* to get it again
- Unlocked, the *New icons* marker (+) in the panel zone can be dragged: programs that were never seen before appear in the panel next to it. Tap the marker to choose whether they appear to its left (default) or right (at the end if there is no neighbour)
- The Claude icon can be coloured in Claude orange (unlocked: select the icon → *Claude orange*)
- Own tiles that run a command (unlock the arrangement → *Edit own tiles*); per tile: output (none, terminal, popup, notification), run as root, success mark, repeat every 10 s to 1 h with the last line on the tile
- Timer tile: freely set, shows the remaining time, ends with a notification that stays until acknowledged, ringing can be switched off
- Options → *Numbers below the icons*: battery and Claude usage (shown as 31/81 %) sit under the icons, which become smaller for it
- Screen sharing in the joint icon is always there: white while nothing is shared, red during a share
- Microphone, camera and screen sharing can be joined into one icon by dragging them onto each other in the icon zones (unlocked); to separate a part again select the joint icon and use *Separate: …*
- Logitech headset (g733-tray): the battery level from its menu is shown on the icon
- KDE Connect: phone battery (also on the icon), ring, send files, commands (needs KDE Connect)
- Tray icons of your applications, including their context menus
- Tray programs seen once stay in the arrangement (visible in the options while they are not running, removable with *Forget*)
- Network, Bluetooth and quota popups are only as high as their list needs
- Icons marked "only when needed" leave the panel while there is nothing to see (for Otter Packages, updates that apt holds back do not count)
- Microphone and camera icons are tinted while in use; a left click mutes the microphone (red while muted), hovering lists the recording programs
- Claude desktop app: 5-hour and weekly plan usage on its tray icon, yellow from 70 %, red from 90 %, each value on its own (can be switched off). Values are current every minute if the Claude CLI is installed and signed in (`curl -fsSL https://claude.ai/install.sh | bash`, then `claude auth login`); without it they come from the app, which renews them every 15 minutes
- Optional monochrome icons, several icon rows, horizontal and vertical panels
- One shared configuration for all panels, optionally mirrored on top panels

## Requirements

- KDE Plasma 6.7 (it uses private Plasma QML modules, so other versions may break)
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

Then add **Plasmatile** to a panel and remove the original system tray. To update, run the same commands with `-u` instead of `-i` and restart the shell:

```bash
systemctl --user restart plasma-plasmashell.service
```

## Development

```bash
./dev.sh              # hot reload in the running panel
tools/nested-test.sh  # isolated virtual Plasma session with a screenshot
```

| Folder | Content |
|---|---|
| `package/` | the plasmoid |
| `native/` | C++ modules |
| `po/` | translations |
| `tools/` | build and test scripts |

## License and credits

Plasmatile's own code is GPL-3.0-or-later (see [LICENSE](LICENSE)).

Large parts of the popups are adapted from [KDE](https://kde.org) Plasma 6.7.4 applets (plasma-workspace, plasma-desktop, plasma-nm, plasma-pa, bluedevil, powerdevil, print-manager, kdeplasma-addons). Those files keep their original copyright and license headers (GPL, LGPL and others); adapted files are marked *Modified for Plasmatile*. Some of them are GPL-2.0-only OR GPL-3.0-only, so the combined work is distributed under the GPL version 3. License texts are in [LICENSES](LICENSES).

Plasmatile is an independent project and is not affiliated with or endorsed by KDE.
