// SPDX-License-Identifier: GPL-3.0-or-later
// like "Squash" of KWin: shrinks on its way to the edge of the screen
//side
vec4 look(vec2 p) {
    float gone = pow(1.0 - uShown, 3.0);
    vec2 middle = vec2(0.5, 0.5 + (0.5 + uReach) * gone);
    return picture(fromDown((toDown(p) - middle) / max(1.0 - gone, 0.01) + 0.5)) * min(1.0, 2.0 * (1.0 - gone));
}
