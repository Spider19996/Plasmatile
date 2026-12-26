// Modified for Plasmatile (2026): from the effect "Fall Apart" (fallapart.cpp) of KWin 6.7.4, turned into a shader for notification popups.
/*
    KWin - the KDE window manager
    This file is part of the KDE project.

    SPDX-FileCopyrightText: 2007 Lubos Lunak <l.lunak@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/
//room screen
uniform float uBlockSize;
float chance(vec2 c) { return fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453); }
vec4 look(vec2 p) {
    float progress = 1.0 - uShown;
    float t = progress * progress * progress;
    vec2 frame = vec2(uFrameWidth, uFrameHeight), corner = CORNER, at = p * SIZE;
    // left pieces generally move to the left, etc.: 100 = the whole width
    vec2 spread = 100.0 / frame * t * 64.0;
    vec2 near = floor((at + spread * (corner + 0.5 * frame)) / (1.0 + spread) / uBlockSize);
    vec4 sum = vec4(0.0);
    // the pieces that may have come here
    for (int i = -3; i <= 3; i++) {
        for (int j = -3; j <= 3; j++) {
            vec2 cell = near + vec2(float(i), float(j));
            vec2 start = cell * uBlockSize;
            if (start.x < -uBlockSize || start.y < -uBlockSize || start.x > uWidth || start.y > uHeight)
                continue;
            vec2 random = floor(vec2(chance(cell), chance(cell + 57.0)) * 21.0) - 10.0;
            vec2 middle = start + 0.5 * uBlockSize;
            vec2 off = at - middle - (start - corner - 0.5 * frame) * spread - random * t * 64.0;
            // also make the fragments rotate around their center
            float a = progress * (chance(cell + 113.0) * 2.0 - 1.0) * 6.2831853;
            off = vec2(cos(a) * off.x + sin(a) * off.y, cos(a) * off.y - sin(a) * off.x);
            if (max(abs(off.x), abs(off.y)) <= 0.5 * uBlockSize) {
                vec4 c = picture((middle + off) / SIZE);
                sum = c + sum * (1.0 - c.a);
            }
        }
    }
    return min(sum, 1.0) * (1.0 - t);
}
