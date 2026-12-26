// like "Fall Apart" of KWin: the pieces fly apart, or together when the popup appears
uniform float uBlockSize;
vec2 chance(vec2 c) {
    return fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5453) - 0.5;
}
vec4 look(vec2 p) {
    float gone = (1.0 - uShown) * (1.0 - uShown);
    vec2 at = (p - 0.5) * SIZE;
    float spread = 1.0 + 1.6 * gone;
    vec2 near = floor(at / spread / uBlockSize);
    vec4 sum = vec4(0.0);
    // the pieces that may have come here
    for (int i = -2; i <= 2; i++) {
        for (int j = -2; j <= 2; j++) {
            vec2 cell = near + vec2(float(i), float(j));
            vec2 middle = (cell + 0.5) * uBlockSize;
            vec2 off = at - middle * spread - chance(cell) * uBlockSize * 3.0 * gone;
            float a = chance(cell + 17.0).x * 6.0 * gone;
            off = vec2(cos(a) * off.x + sin(a) * off.y, cos(a) * off.y - sin(a) * off.x);
            vec2 inside = step(vec2(-0.5 * uBlockSize), off) * step(off, vec2(0.5 * uBlockSize) - 0.0001);
            if (inside.x * inside.y > 0.0) {
                vec4 c = picture((middle + off) / SIZE + 0.5);
                sum = c + sum * (1.0 - c.a);
            }
        }
    }
    return sum * smoothstep(0.0, 0.5, uShown);
}
