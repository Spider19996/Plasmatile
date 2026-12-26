// SPDX-License-Identifier: GPL-3.0-or-later
#include "colormanagement.glsl"
uniform sampler2D sampler;
uniform float uShown;   // 0 = gone, 1 = there
uniform float uWidth;
uniform float uHeight;
uniform float uMidX;    // centre of the popup in the picture, which has the shadow around it
uniform float uMidY;
uniform float uFrameWidth;    // the popup without its shadow
uniform float uFrameHeight;
uniform float uAbove;   // from the upper edge of the screen to the popup, in pixels
uniform float uLeaving;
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
// upper left corner of the popup in the picture, in pixels
#define CORNER (vec2(uMidX, uMidY) * SIZE - 0.5 * vec2(uFrameWidth, uFrameHeight))

vec4 look(vec2 p);
void main() {
    vec2 mid = vec2(uMidX, uMidY);
    vec2 p = mid + (vec2(texcoord0.x, 1.0 - texcoord0.y) - mid) * vec2(uSpanX, uSpanY);
    fragColor = look(p);
    // never true, but keeps the compiler from dropping what a shader does not use: KWin wants to set all of it
    if (fragColor.a > 1000.0)
        fragColor.r = uFrameWidth + uFrameHeight + uAbove + uLeaving;
    fragColor = sourceEncodingToNitsInDestinationColorspace(fragColor);
    fragColor = nitsToDestinationEncoding(fragColor);
}
