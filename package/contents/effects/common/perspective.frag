// The view of KWin's "Glide" and "Sheet", backwards: which point of the popup is seen at p. All in pixels from the edge it
// turns around; centre: middle of the picture. The popup is turned by "angle" (> 0: the other end goes away from the
// viewer), "distance" away, its height scaled and moved up by "up".
vec2 seen(vec2 p, vec2 centre, float angle, float distance, float scale, float up) {
    const float eye = 1100.0;
    vec2 q = p - centre;
    float depth = scale * (cos(angle) - q.y * sin(angle) / eye);
    if (depth <= 0.0)
        return vec2(-1.0e6);
    float y = (q.y * (1.0 + distance / eye) + centre.y + scale * up) / depth;
    float back = 1.0 + (scale * y * sin(angle) + distance) / eye;
    return back <= 0.0 ? vec2(-1.0e6) : vec2(centre.x + q.x * back, y);
}
