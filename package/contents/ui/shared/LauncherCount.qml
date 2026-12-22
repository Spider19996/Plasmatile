// Unread number a program reports to the taskbar (Unity launcher API), read by the taskbar's own
// listener: event-based, nothing is polled. Loaded through a Loader, because the module only
// exists inside plasmashell.
import QtQuick
import plasma.applet.org.kde.plasma.taskmanager as Taskbar

Item {
    property alias url: launcher.launcherUrl
    readonly property string count: launcher.countVisible && launcher.count > 0 ? String(launcher.count) : ""
    readonly property string progress: launcher.progressVisible ? launcher.progress + "%" : ""
    Taskbar.SmartLauncherItem { id: launcher }
}
