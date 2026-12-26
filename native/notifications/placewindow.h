// SPDX-License-Identifier: GPL-3.0-or-later
// Transparent window at a fixed place above everything, with the role of a notification:
// not listed as a window and not counted as a fullscreen window (used by PlacePicker.qml)
#pragma once

#include <KWindowSystem>
#include <KX11Extras>
#include <PlasmaQuick/PlasmaShellWaylandIntegration>
#include <QPlatformSurfaceEvent>
#include <QQuickWindow>

class PlaceWindow : public QQuickWindow
{
    Q_OBJECT
    QML_ELEMENT
public:
    PlaceWindow()
    {
        setColor(Qt::transparent);
        setFlags(Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint);
        auto shell = PlasmaShellWaylandIntegration::get(this);
        shell->setRole(QtWayland::org_kde_plasma_surface::role_notification);
        shell->setTakesFocus(true);
        if (KWindowSystem::isPlatformX11()) {
            KX11Extras::setType(winId(), NET::Notification);
        }
    }

protected:
    bool event(QEvent *e) override
    {
        if (e->type() == QEvent::PlatformSurface
            && static_cast<QPlatformSurfaceEvent *>(e)->surfaceEventType() == QPlatformSurfaceEvent::SurfaceCreated) {
            PlasmaShellWaylandIntegration::get(this)->setPosition(position());
        }
        return QQuickWindow::event(e);
    }
    void moveEvent(QMoveEvent *e) override
    {
        PlasmaShellWaylandIntegration::get(this)->setPosition(e->pos());
        QQuickWindow::moveEvent(e);
    }
};
