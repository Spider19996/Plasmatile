// like "Magic Lamp" of KWin: poured out of the edge of the screen and sucked into it again
//side
vec4 look(vec2 p) {
    vec2 q = toDown(p);
    float gone = 1.0 - uShown, end = 1.0 + uReach;
    float narrow = smoothstep(0.0, 0.5, gone);
    float moved = smoothstep(0.2, 1.0, gone) * end;
    if (q.y > end)
        return vec4(0.0);
    float width = mix(1.0, mix(1.0, 0.04, smoothstep(0.0, 1.0, q.y / end)), narrow);
    return picture(fromDown(vec2(0.5 + (q.x - 0.5) / width, q.y - moved)));
}
