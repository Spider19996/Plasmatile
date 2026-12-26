// SPDX-License-Identifier: GPL-3.0-or-later
#include "colormanagement.glsl"
uniform sampler2D sampler;
uniform float uShown;   // 0 = gone, 1 = there
uniform float uWidth;
uniform float uHeight;
uniform float uMidX;    // centre of the popup in the picture, which has the shadow around it
uniform float uMidY;
uniform float uSpanX;   // how much larger the window is drawn
uniform float uSpanY;
in vec2 texcoord0;
out vec4 fragColor;
#define SIZE vec2(uWidth, uHeight)

// p: 0,0 = upper left corner of the picture, 1,1 = lower right one; nothing around it
vec4 picture(vec2 p) {
    if (p.x < 0.0 || p.y < 0.0 || p.x > 1.0 || p.y > 1.0)
        return vec4(0.0);
    return texture(sampler, vec2(p.x, 1.0 - p.y));
}
float easeOut(float t) { return 1.0 - pow(1.0 - t, 3.0); }

// p tilted away by "angle" around its upper edge, in pixels from there; > 0: the lower end goes back
vec2 tilted(vec2 p, float angle, float distance) {
    float depth = distance * cos(angle) - p.y * sin(angle);
    if (depth <= 0.0)
        return vec2(-1.0e6);
    float v = p.y * distance / depth;
    return vec2(p.x * (distance + v * sin(angle)) / distance, v);
}

vec4 look(vec2 p);
void main() {
    vec2 mid = vec2(uMidX, uMidY);
    vec2 p = mid + (vec2(texcoord0.x, 1.0 - texcoord0.y) - mid) * vec2(uSpanX, uSpanY);
    fragColor = look(p);
    fragColor = sourceEncodingToNitsInDestinationColorspace(fragColor);
    fragColor = nitsToDestinationEncoding(fragColor);
}
