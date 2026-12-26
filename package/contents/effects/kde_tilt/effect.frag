// Modified for Plasmatile (2026): from the effect "Glide" (glide.cpp) of KWin 6.7.4, turned into a shader for notification popups.
/*
    KWin - the KDE window manager
    This file is part of the KDE project.

    SPDX-FileCopyrightText: 2007 Philip Falkner <philip.falkner@gmail.com>
    SPDX-FileCopyrightText: 2009 Martin Gräßlin <mgraesslin@kde.org>
    SPDX-FileCopyrightText: 2010 Alexandre Pereira <pereira.alex@gmail.com>
    SPDX-FileCopyrightText: 2018 Vlad Zahorodnii <vlad.zahorodnii@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/
//perspective
uniform float uInEdge;    // 0 = top, 1 = right, 2 = bottom, 3 = left
uniform float uOutEdge;
uniform float uAngle;
uniform float uDistance;
vec4 look(vec2 p) {
    bool leaving = uLeaving > 0.5;
    int edge = int((leaving ? uOutEdge : uInEdge) + 0.5);
    float gone = pow(1.0 - uShown, 3.0);
    // turned so that the edge is on top
    vec2 size = SIZE, corner = CORNER, frame = vec2(uFrameWidth, uFrameHeight), at = p * size;
    if (edge == 2) {
        at.y = size.y - at.y;
        corner.y = size.y - corner.y - frame.y;
    } else if (edge != 0) {
        at = edge == 3 ? at.yx : vec2(at.y, size.x - at.x);
        corner = edge == 3 ? corner.yx : vec2(corner.y, size.x - corner.x - frame.x);
        size = size.yx;
    }
    vec2 q = seen(at - corner, 0.5 * size - corner, radians(uAngle) * gone, uDistance * gone, 1.0, 0.0) + corner;
    if (edge == 2)
        q.y = size.y - q.y;
    else if (edge != 0)
        q = edge == 3 ? q.yx : vec2(size.y - q.y, q.x);
    return picture(q / SIZE) * mix(1.0, leaving ? 0.0 : 0.4, gone);
}
