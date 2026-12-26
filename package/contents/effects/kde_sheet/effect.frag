// Modified for Plasmatile (2026): from the effect "Sheet" (sheet.cpp) of KWin 6.7.4, turned into a shader for notification popups.
/*
    KWin - the KDE window manager
    This file is part of the KDE project.

    SPDX-FileCopyrightText: 2007 Philip Falkner <philip.falkner@gmail.com>
    SPDX-FileCopyrightText: 2009 Martin Gräßlin <mgraesslin@kde.org>
    SPDX-FileCopyrightText: 2018 Vlad Zahorodnii <vlad.zahorodnii@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/
//perspective
//room above
vec4 look(vec2 p) {
    float t = max(uShown, 0.001);
    vec2 q = seen(p * SIZE - CORNER, 0.5 * SIZE - CORNER, -radians(60.0) * (1.0 - t), 0.0, t, uAbove * (1.0 - t));
    return picture((q + CORNER) / SIZE) * t;
}
