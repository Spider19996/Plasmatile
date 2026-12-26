uniform float uSide;    // 1 = top, 2 = right, 3 = bottom, 4 = left
uniform float uReach;   // from the popup to there, in sizes of the popup
// turned so that the way leads down, and back
vec2 toDown(vec2 p) {
    int side = int(uSide + 0.5);
    return side == 3 ? p : side == 1 ? vec2(p.x, 1.0 - p.y) : side == 2 ? p.yx : vec2(p.y, 1.0 - p.x);
}
vec2 fromDown(vec2 p) {
    int side = int(uSide + 0.5);
    return side == 3 ? p : side == 1 ? vec2(p.x, 1.0 - p.y) : side == 2 ? p.yx : vec2(1.0 - p.y, p.x);
}
