// SPDX-License-Identifier: GPL-3.0-or-later
// Runs one of the shaders next to it on notification popups. KWin's own versions of these animations are compiled in and
// skip notifications. Built like the effect "Scale" of KWin by Vlad Zahorodnii. tools/notification-effect.sh puts the parts together.
"use strict";

const SETTINGS = {/*SETTINGS*/};   // key: default
const ROOM = "/*ROOM*/";

class PopupEffect {
    constructor() {
        this.shader = effect.addFragmentShader(Effect.MapTexture, "effect.frag");
        effect.configChanged.connect(this.loadConfig.bind(this));
        effects.windowAdded.connect(w => this.run(w, true));
        effects.windowClosed.connect(w => this.run(w, false));
        effects.windowDataChanged.connect(this.grabbed.bind(this));
        this.loadConfig();
    }

    loadConfig() {
        this.duration = effect.readConfig("Duration", 500);
        this.settings = {};
        for (const key in SETTINGS)
            this.settings[key] = Number(effect.readConfig(key, SETTINGS[key]));
    }

    static shouldAnimateWindow(window) {
        return true;
    }

    // everything the shader needs is given with the animation, so that several popups can differ
    values(window) {
        const g = window.geometry, e = window.expandedGeometry || g;
        const area = window.screen ? window.screen.geometry : effects.virtualScreenGeometry;
        const v = { uWidth: e.width, uHeight: e.height,
            uMidX: (g.x + g.width / 2 - e.x) / e.width, uMidY: (g.y + g.height / 2 - e.y) / e.height,
            uFrameWidth: g.width, uFrameHeight: g.height, uAbove: g.y - area.y, uSpanX: 1.6, uSpanY: 1.6 };
        for (const key in this.settings)
            v["u" + key] = this.settings[key];
        if ("Side" in this.settings) {
            // 0 = the nearer of the upper and lower edge, 1 = top, 2 = right, 3 = bottom, 4 = left
            const side = this.settings.Side || (g.y + g.height / 2 < area.y + area.height / 2 ? 1 : 3);
            const upright = side === 1 || side === 3, size = upright ? e.height : e.width;
            const room = side === 1 ? e.y - area.y : side === 3 ? area.y + area.height - e.y - e.height
                : side === 4 ? e.x - area.x : area.x + area.width - e.x - e.width;
            // the way to the edge of the screen in sizes of the popup
            v.uSide = side;
            v.uReach = Math.max(0.3, room / size);
            v.uSpanX = upright ? 1.2 : 1.2 + 2 * v.uReach;
            v.uSpanY = upright ? 1.2 + 2 * v.uReach : 1.2;
        }
        // how far around the popup the shader may draw
        if (ROOM === "above") {   // comes down from the upper edge of the screen
            v.uSpanY = 1.6 + v.uAbove / 2 / e.height;
        } else if (ROOM === "screen") {
            v.uSpanX = 2 * area.width / e.width;
            v.uSpanY = 2 * area.height / e.height;
        }
        return v;
    }

    run(window, opening) {
        if (effects.hasActiveFullScreenEffect || !PopupEffect.shouldAnimateWindow(window) || !window.visible
                || (!opening && window.skipsCloseAnimation)
                || effect.isGrabbed(window, opening ? Effect.WindowAddedGrabRole : Effect.WindowClosedGrabRole))
            return;
        // closed while still coming in: back from where it is
        const before = window.popupAnimation;
        const shown = before ? Math.min(1, (Date.now() - window.popupSince) / this.duration) : 1;
        const v = this.values(window);
        v.uLeaving = opening ? 0 : 1;
        // the window is drawn larger and the shader makes up for it: room for what leaves the popup
        const animations = [{ type: Effect.Scale, from: { value1: v.uSpanX, value2: v.uSpanY }, to: { value1: v.uSpanX, value2: v.uSpanY } }];
        for (const name in v)
            animations.push({ type: Effect.ShaderUniform, fragmentShader: this.shader, uniform: name, from: v[name], to: v[name] });
        animations.push({ type: Effect.ShaderUniform, fragmentShader: this.shader, uniform: "uShown", from: opening ? 0 : shown, to: opening ? 1 : 0 });
        window.popupSince = Date.now();
        window.popupAnimation = animate({ window: window, duration: opening ? this.duration : Math.max(1, this.duration * shown), curve: QEasingCurve.Linear, animations: animations });
        if (before)
            cancel(before);   // only now: without any animation KWin would drop a closed window
    }

    grabbed(window, role) {
        if ((role === Effect.WindowAddedGrabRole || role === Effect.WindowClosedGrabRole) && window.popupAnimation
                && effect.isGrabbed(window, role)) {
            cancel(window.popupAnimation);
            delete window.popupAnimation;
        }
    }
}

new PopupEffect();
