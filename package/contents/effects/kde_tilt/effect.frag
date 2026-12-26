// like "Glide" of KWin: the popup tilts in around one of its edges
uniform float uEdge;    // 0 = top, 1 = right, 2 = bottom, 3 = left
uniform float uAngle;
vec4 look(vec2 p) {
    float t = easeOut(uShown);
    vec2 size = SIZE;
    int edge = int(uEdge + 0.5);
    // turned so that the edge is on top
    vec2 q = edge == 0 ? p : edge == 2 ? vec2(p.x, 1.0 - p.y) : edge == 3 ? p.yx : vec2(p.y, 1.0 - p.x);
    if (edge == 1 || edge == 3)
        size = size.yx;
    q = tilted((q - vec2(0.5, 0.0)) * size, radians(uAngle) * (1.0 - t), 2.0 * max(size.x, size.y)) / size + vec2(0.5, 0.0);
    q = edge == 0 ? q : edge == 2 ? vec2(q.x, 1.0 - q.y) : edge == 3 ? q.yx : vec2(1.0 - q.y, q.x);
    return picture(q) * t;
}
