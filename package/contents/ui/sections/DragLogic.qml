// SPDX-License-Identifier: GPL-3.0-or-later
// Drag and drop: the same calculation gives the preview while dragging and the result on release.
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

QtObject {
    id: logic
    required property var root
    property Item area: null        // overview (coordinate system of the preview)
    property var sections: null     // repeater of the sections
    property var zones: null        // repeater of the icon zones
    property Item hidden: null      // icon zone "hidden" (the only drop target for hiding)

    property var plan: null         // { id, source, form: tile|bar|icon|hide, ... }
    property var rect: null         // target area in coordinates of area
    property var shifts: ({})       // "tile:wifi" -> offset of the other elements

    // Smooth drop: the others slide to their places, the dragged element slides to its target before the change is applied
    property bool animate: true
    property string dragKey: ""
    property point dragT: Qt.point(0, 0)
    property point dragOrigin: Qt.point(0, 0)
    property var pendingPlan: null
    property var pendingBar: null
    readonly property Timer settleTimer: Timer { interval: 160; onTriggered: logic.finish() }
    function copy(o) { return Object.assign({}, o) }
    // the dragged element: first it keeps its place under the pointer, then the move to the target is animated
    function settle(key, target) {
        animate = false
        const s = copy(shifts); s[key] = Qt.point(dragT.x, dragT.y); shifts = s
        animate = true
        const s2 = copy(s); s2[key] = target; shifts = s2
        settleTimer.restart()
    }
    function finish() {
        const p = pendingPlan, b = pendingBar
        pendingPlan = null; pendingBar = null
        if (p) apply(p)
        if (b) root.moveBarItem(b.id, b.index)
        root.rebuildEntries()      // synchronous: the new order is there when the offsets are reset
        animate = false
        plan = null; rect = null; shifts = ({}); barDrop = null; dragKey = ""
        Qt.callLater(() => { logic.animate = true })
    }
    readonly property real gap: Kirigami.Units.smallSpacing
    function shiftX(key) { return shifts[key] ? shifts[key].x : 0 }
    function shiftY(key) { return shifts[key] ? shifts[key].y : 0 }
    // centre of an element while dragging, without counting its own offset
    function center(item, t, to) { return item.parent.mapToItem(to, item.x + item.width / 2 + t.x, item.y + item.height / 2 + t.y) }
    function insertBefore(full, id, before) {
        const l = full.filter(x => x !== id)
        const at = before ? l.indexOf(before) : -1
        l.splice(at < 0 ? l.length : at, 0, id)
        return l
    }
    function sectionItem(id) {
        for (let i = 0; i < sections.count; i++) {
            const o = sections.itemAt(i)
            if (o && o.visible && o.modelData === id) return o
        }
        return null
    }
    // Position of a section in coordinates of area (the sections are in a grid)
    function geo(o) { const p = o.parent.mapToItem(area, o.x, o.y); return Qt.rect(p.x, p.y, o.width, o.height) }
    function inside(r, c) { return c.x >= r.x && c.x <= r.x + r.width && c.y >= r.y && c.y <= r.y + r.height }
    property Item tileGrid: null
    function overHidden(c) {
        if (!hidden || !hidden.visible) return false
        const o = hidden.mapToItem(area, 0, 0)
        return c.y >= o.y && c.y <= o.y + hidden.height
    }

    // ---- Preview per target form --------------------------------------
    function toHidden(id, source) {
        shifts = ({})
        const o = hidden.mapToItem(area, 0, 0)
        rect = Qt.rect(o.x, o.y, hidden.width, hidden.height)
        plan = { id: id, source: source, form: "hide" }
    }
    // c = centre of the dragged element: at the left/right edge of a row it goes beside, otherwise above/below
    function toBar(id, source, c, height) {
        const all = root.mirrored ? root.sectionRows.slice().reverse() : root.sectionRows   // rows as they are seen
        const rows = all.map(r => r.filter(x => x !== id)).filter(r => r.length)
        const box = r => r.map(x => geo(sectionItem(x)))
        const boxes = rows.map(box)
        const top = g => Math.min(...g.map(b => b.y)), tall = g => Math.max(...g.map(b => b.height))
        let n = 0, beside = -1, col = 0
        for (let k = 0; k < rows.length; k++) {
            const y = top(boxes[k]), h = tall(boxes[k])
            if (rows[k].length < 2 && c.y > y && c.y < y + h && Math.abs(c.x - area.width / 2) > area.width * 0.18) {
                beside = k; col = c.x < area.width / 2 ? 0 : 1
                break
            }
            if (y + h / 2 < c.y) n++
        }
        const next = rows.map(r => r.slice())
        if (beside >= 0) { next[beside].splice(col, 0, id); n = beside }
        else next.splice(n, 0, [id])

        let y = all.length ? top(box(all[0])) : 0
        const s = {}
        let target = Qt.rect(0, y, area.width, height)
        next.forEach((r, k) => {
            const others = r.filter(x => x !== id)
            let h = others.length ? Math.max(...others.map(x => sectionItem(x).height)) : height
            for (const x of others) s["sec:" + x] = Qt.point(0, y - geo(sectionItem(x)).y)
            if (k === n) {
                const half = (area.width - gap) / 2
                target = r.length > 1 ? Qt.rect(r.indexOf(id) * (half + gap), y, half, h) : Qt.rect(0, y, area.width, h)
            }
            y += h + area.spacing
        })
        shifts = s
        rect = target
        plan = { id: id, from: id, source: source, form: "bar", rows: root.mirrored ? next.slice().reverse() : next }
    }
    function toTile(id, source, item, t) {
        const g = tileGrid
        const others = root.tileIds.filter(x => x !== id && !root.itemOff(x))
        const cols = g.perRow, cw = (g.width - (cols - 1) * gap) / cols, ch = Kirigami.Units.gridUnit * 4
        const p = center(item, t, g)
        const col = Math.max(0, Math.min(cols - 1, Math.floor(p.x / (cw + gap))))
        const n = Math.max(0, Math.min(others.length, Math.floor(Math.max(0, p.y) / (ch + gap)) * cols + col))
        const pos = k => Qt.point((k % cols) * (cw + gap), Math.floor(k / cols) * (ch + gap))
        const shown = root.tileIds.filter(x => !root.itemOff(x))
        const s = {}
        others.forEach((x, k) => {
            const old = shown.indexOf(x), a = pos(old), b = pos(k < n ? k : k + 1)
            s["tile:" + x] = Qt.point(b.x - a.x, b.y - a.y)
        })
        shifts = s
        const o = g.mapToItem(area, pos(n).x, pos(n).y)
        rect = Qt.rect(o.x, o.y, cw, ch)
        plan = { id: id, from: id, source: source, form: "tile", before: n < others.length ? others[n] : "" }
    }
    function overTiles(c) {
        const t = sectionItem("tiles")
        return !!t && !!tileGrid && inside(geo(t), c)
    }

    // ---- Dragging -----------------------------------------------------------
    function track(key, item, t) { dragKey = key; dragT = Qt.point(t.x, t.y); const o = item.parent.mapToItem(area, item.x, item.y); dragOrigin = Qt.point(o.x, o.y) }
    function dragTile(id, item, t) {
        track("tile:" + id, item, t)
        const c = center(item, t, area)
        if (overHidden(c)) { toHidden(id, "tile"); return }
        const a = root.moduleOf(id), icons = sectionItem("icons")
        if (a && zones && icons && inside(geo(icons), c)) { toZone(a.pluginName, "tile", c, Kirigami.Units.gridUnit * 3); return }
        const g = center(item, t, tileGrid)
        const bar = root.barIdFor(id)
        const beside = c.x < 0 || c.x > area.width || Math.abs(g.x - tileGrid.width / 2) > tileGrid.width / 2 + item.width / 2
        if (bar && (beside || g.y < -item.height / 2 || g.y > tileGrid.height + item.height / 2))
            toBar(bar, "tile", c, Kirigami.Units.gridUnit * 3)
        else toTile(id, "tile", item, t)
    }
    function dragSection(sec, t) {
        const id = sec.modelData
        const r = geo(sec)
        dragKey = "sec:" + id; dragT = Qt.point(t.x, t.y); dragOrigin = Qt.point(r.x, r.y)
        const c = Qt.point(r.x + r.width / 2 + t.x, r.y + r.height / 2 + t.y)
        const fixed = id === "tiles" || id === "icons"
        const tile = root.tileIdFor(id)
        const a = fixed ? null : root.moduleOf(id)
        const icons = sectionItem("icons")
        if (!fixed && overHidden(c)) toHidden(id, "bar")
        else if (a && zones && icons && inside(geo(icons), c)) toZone(a.pluginName, "bar", c, Kirigami.Units.gridUnit * 3)
        else if (tile && overTiles(c)) toTile(tile, "bar", sec, t)
        else toBar(id, "bar", c, sec.height)
    }
    // ---- Release --------------------------------------------------------
    function cancel() { settleTimer.stop(); pendingPlan = null; pendingBar = null; plan = null; rect = null; shifts = ({}); dragKey = "" }
    function drop() {
        const p = plan, r = rect
        if (!p) { cancel(); return }
        if (!dragKey || !r || p.merge) { pendingPlan = p; finish(); return }
        pendingPlan = p
        settle(dragKey, Qt.point(r.x - dragOrigin.x, r.y - dragOrigin.y))
    }
    function apply(p) {
        const cfg = Plasmoid.configuration
        if (p.form === "hide") { root.hideItem(p.id); return }
        if (p.form === "icon") {
            if (p.split) root.splitCombo(p.id)
            // joined: the part also goes into the zone of the icon it joins (it is shown there as one icon)
            if (p.merge) {
                root.mergeCombo(p.id, p.merge)
                // all parts go into the zone of the icon they join
                for (const x of root.comboKinds) if (x !== p.id && root.inCombo(x) && root.locOf(x) !== p.zone && root.entries.some(e => e.id === x)) root.moveToZone(x, p.zone, p.index)
            }
            if (p.source !== "icon") root.showIcon(p.id)
            root.moveToZone(p.id, p.zone, p.index)
            return
        }
        root.showForm(p.id)
        if (p.form === "tile") {
            if (p.id === p.from && root.sectionIds.indexOf(p.id) >= 0) cfg.sectionList = root.sectionIds.filter(x => x !== p.id)
            cfg.tileList = insertBefore(root.tileIds, p.id, p.before)
        } else {
            if (root.tileIds.indexOf(p.id) >= 0) cfg.tileList = root.tileIds.filter(x => x !== p.id)
            root.saveRows(p.rows)
        }
    }

    // ---- Icons in the panel: the others make room ------------
    property var barDrop: null      // { id, index, x, y }
    // tail: the open button while it sits next to the grid; it then counts as the last slot
    function dragBar(id, item, t, row, slots, tail) {
        const spots = [], ids = []
        for (let i = 0; i < slots.count; i++) {
            const o = slots.itemAt(i)
            if (!o || !o.shown) continue
            ids.push(o.modelData)
            spots.push(Qt.point(o.x, o.y + o.lift))
        }
        if (tail && tail.visible) { ids.push(root.toggleId); spots.push(Qt.point(tail.x - row.x, tail.y - row.y)) }
        const from = ids.indexOf(id)
        if (from < 0) return
        dragKey = "bar:" + id; dragT = Qt.point(t.x, t.y)
        const cx = spots[from].x + item.width / 2 + t.x, cy = spots[from].y + item.height / 2 + t.y
        let n = 0, best = 1e9
        spots.forEach((p, k) => {
            const d = Math.hypot(p.x + item.width / 2 - cx, p.y + item.height / 2 - cy)
            if (d < best) { best = d; n = k }
        })
        const others = ids.filter(x => x !== id)
        const s = {}
        others.forEach((x, k) => {
            const a = spots[ids.indexOf(x)], b = spots[k < n ? k : k + 1]
            s["bar:" + x] = Qt.point(b.x - a.x, b.y - a.y)
        })
        shifts = s
        const all = root.barIds.concat(tail && tail.visible ? [root.toggleId] : []).filter(x => x !== id)
        const index = n < others.length ? all.indexOf(others[n]) : all.length
        barDrop = { id: id, index: index, x: spots[n].x, y: spots[n].y, dx: spots[n].x - spots[from].x, dy: spots[n].y - spots[from].y }
    }
    function dropBar() {
        const d = barDrop
        if (!d) { shifts = ({}); return }
        pendingBar = d
        settle("bar:" + d.id, Qt.point(d.dx, d.dy))
    }

    // ---- Icons: zones in the popup -----------------------------------
    // Module icon dragged out of the icon area: becomes a tile or section
    function iconToForm(id, cell, t) {
        const a = root.appletById(id)
        const icons = sectionItem("icons")
        if (!a || !icons) return false
        const c = center(cell, t, area)
        if (inside(geo(icons), c)) return false
        const ids = root.formIds(a)
        const tile = ids.find(f => root.tileDefs[f]) || ""
        const bar = ids.find(f => root.sectionIds.indexOf(f) >= 0) || (tile ? root.barIdFor(tile) : "")
        if (tile && (overTiles(c) || !bar)) toTile(tile, "icon", cell, t)
        else if (bar) toBar(bar, "icon", c, Kirigami.Units.gridUnit * 3)
        else return false
        return true
    }
    // part: a joint icon is being pulled apart: the id of the part that is dragged out (else the cell's own icon)
    function dragIcon(id, cell, t, part) {
        const pid = part || id
        track("icon:" + id, cell, t)
        if (!part && id !== root.toggleId && id !== root.newId && iconToForm(id, cell, t)) return
        toZone(pid, "icon", center(cell, t, area), cell.height, !!part)
    }
    // Over the middle of another icon that it can join (microphone, camera, screen sharing)?
    function groupable(x) { return x === root.micId || x === root.camId || x === root.shareId }
    function mergeTarget(id, e) {
        if (!groupable(id) || e.id === id) return false
        if (e.parts && e.parts.indexOf(id) >= 0) return false
        return groupable(e.id) || !!e.combo
    }
    // Cell k of a zone grid that holds "count" icons: every zone and every row has its own cell width
    function cellRect(g, count, k, ch) {
        const lay = root.spread(count, Math.floor((g.width + g.spacing) / (g.minCell + g.spacing)))
        let idx = 0, row = 0
        while (idx < count) {
            const inRow = lay.inRow(idx), w = root.cellWidth(g.width, inRow, g.spacing)
            if (k < idx + inRow) return Qt.rect((k - idx) * (w + g.spacing), row * (ch + g.spacing), w, ch)
            idx += inRow; row++
        }
        return Qt.rect(0, row * (ch + g.spacing), g.width, ch)
    }
    // c = centre of the dragged element (coordinates of area): slot in the nearest icon zone
    function toZone(id, source, c, ch, split) {
        let best = null, bd = 1e9
        for (let i = 0; i < zones.count; i++) {
            const z = zones.itemAt(i)
            if (!z || !z.visible) continue
            const o = z.mapToItem(area, 0, 0)
            const d = c.y < o.y ? o.y - c.y : Math.max(0, c.y - o.y - z.height)
            if (d < bd) { bd = d; best = z }
        }
        if (!best) return
        const g = best.grid
        const p = area.mapToItem(g, c.x, c.y)
        const others = best.items.filter(e => e.id !== id)
        // slot whose centre is nearest to the pointer, in the layout the zone will have with the dragged icon in it
        let n = 0, nd = 1e9
        for (let k = 0; k <= others.length; k++) {
            const r = cellRect(g, others.length + 1, k, ch)
            const d = Math.hypot(p.x - (r.x + r.width / 2), p.y - (r.y + r.height / 2))
            if (d < nd) { nd = d; n = k }
        }
        // over the middle of a joinable icon as it is drawn right now (with the offsets of the others): join them.
        // The offsets stay as they are then, so the target does not run away from the pointer
        for (let k = 0; k < best.items.length; k++) {
            const e = best.items[k]
            if (e.id === id || !mergeTarget(id, e)) continue
            const c0 = cellRect(g, best.items.length, k, ch)
            const r = Qt.rect(c0.x + shiftX("icon:" + e.id), c0.y + shiftY("icon:" + e.id), c0.width, c0.height)
            if (p.x > r.x + r.width * 0.2 && p.x < r.x + r.width * 0.8 && p.y > r.y + r.height * 0.2 && p.y < r.y + r.height * 0.8) {
                const q = g.mapToItem(area, c0.x, c0.y)
                rect = Qt.rect(q.x, q.y, c0.width, c0.height)
                plan = { id: id, source: source, form: "icon", zone: best.modelData.key, index: Math.min(k, others.length), merge: e.id, split: !!split }
                return
            }
        }
        const s = {}
        for (let i = 0; i < zones.count; i++) {
            const z = zones.itemAt(i)
            if (!z) continue
            const rest = z.items.filter(e => e.id !== id)
            const total = z === best ? rest.length + 1 : rest.length
            rest.forEach((e, k) => {
                const a = cellRect(z.grid, z.items.length, z.items.findIndex(x => x.id === e.id), ch)
                const b = cellRect(z.grid, total, z === best && k >= n ? k + 1 : k, ch)
                s["icon:" + e.id] = Qt.point(b.x - a.x, b.y - a.y)
            })
        }
        shifts = s
        const t = cellRect(g, others.length + 1, n, ch)
        const o = g.mapToItem(area, t.x, t.y)
        rect = Qt.rect(o.x, o.y, t.width, t.height)
        plan = { id: id, source: source, form: "icon", zone: best.modelData.key, index: n, split: !!split }
    }
}
