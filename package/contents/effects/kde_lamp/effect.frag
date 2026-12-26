// Modified for Plasmatile (2026): from the effect "Magic Lamp" (magiclamp.cpp) of KWin 6.7.4, turned into a shader for notification popups.
/*
    KWin - the KDE window manager
    This file is part of the KDE project.

    SPDX-FileCopyrightText: 2008 Martin Gräßlin <mgraesslin@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/
// based on minimize animation by Rivo Laks <rivolaks@hot.ee>
//side
// where the line y of the popup is; lines near the upper end are slowed down
float moved(float y, float height, float way, float progress) {
    float factor = (y + (height - y) * progress) / height;
    return (way + y) * progress * factor * factor * factor;
}
vec4 look(vec2 p) {
    float progress = 1.0 - uShown;
    bool upright = int(uSide + 0.5) % 2 == 1;
    vec2 size = upright ? SIZE : SIZE.yx;
    vec2 frame = upright ? vec2(uFrameWidth, uFrameHeight) : vec2(uFrameHeight, uFrameWidth);
    vec2 corner = 0.5 * (size - frame);
    vec2 at = toDown(p) * size - corner;
    float way = frame.y + uReach * size.y;   // to the edge of the screen
    if (at.y > way)
        return vec4(0.0);
    // the line that has come here
    float low = -corner.y, high = size.y;
    for (int i = 0; i < 18; i++) {
        float y = 0.5 * (low + high);
        if (y + moved(y, frame.y, way, progress) < at.y)
            low = y;
        else
            high = y;
    }
    float narrow = min(abs(moved(low, frame.y, way, progress) / (way - low)), 1.0);
    if (narrow > 0.999)
        return vec4(0.0);
    // moved towards the middle
    float x = (at.x - 0.5 * frame.x * narrow) / (1.0 - narrow);
    return picture(fromDown((vec2(x, low) + corner) / size));
}
