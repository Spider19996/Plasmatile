// like "Sheet" of KWin: small and tilted at first, it swings to its place from above
vec4 look(vec2 p) {
    float t = easeOut(uShown);
    vec2 q = (p - vec2(0.5, -0.6 * (1.0 - t))) * SIZE / max(t, 0.01);
    return picture(tilted(q, radians(60.0) * (1.0 - t), 1.5 * uWidth) / SIZE + vec2(0.5, 0.0)) * t;
}
