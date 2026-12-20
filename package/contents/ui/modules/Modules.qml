// SPDX-License-Identifier: GPL-3.0-or-later
// All tray modules of Plasmatile (instead of hosted original applets). Order as in the original system tray.
import QtQuick
import "../applets/notifications" as Notif
import "../applets/devicenotifier" as Dev
import "../applets/diskquota" as DQ
import "../applets/showdesktop" as SD
import "../applets/clock" as Clk
import "../applets/session" as Ses

Item {
    readonly property var list: [notifications, clipboard, device, inputMethod, kbLayout, kbIndicator, media, network, bluetooth,
                                 volume, profile, awake, brightness, printer, camera, microphone, timerModule, diskQuota, kdeConnect, showDesktop, minimizeAll,
                                 clockModule, weekModule, sessionModule]
    Notif.NotificationsModule { id: notifications }
    ClipboardModule { id: clipboard }
    Dev.DeviceModule { id: device }
    InputMethodModule { id: inputMethod }
    KeyboardLayoutModule { id: kbLayout }
    KeyboardIndicatorModule { id: kbIndicator }
    MediaModule { id: media }
    NetworkModule { id: network }
    BluetoothModule { id: bluetooth }
    VolumeModule { id: volume }
    ProfileModule { id: profile }
    AwakeModule { id: awake }
    BrightnessModule { id: brightness }
    PrinterModule { id: printer }
    CameraModule { id: camera }
    MicrophoneModule { id: microphone }
    TimerModule { id: timerModule }
    DQ.DiskQuotaModule { id: diskQuota }
    KdeConnectModule { id: kdeConnect }
    SD.ShowDesktopModule { id: showDesktop }
    SD.MinimizeAllModule { id: minimizeAll }
    Clk.ClockModule { id: clockModule }
    Clk.WeekModule { id: weekModule }
    Ses.SessionModule { id: sessionModule }
}
