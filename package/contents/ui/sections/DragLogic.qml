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
    function dragTile(id, item, t) {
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
    function cancel() { plan = null; rect = null; shifts = ({}) }
    function drop() {
        const p = plan
        cancel()
        if (!p) return
        const cfg = Plasmoid.configuration
        if (p.form === "hide") { root.hideItem(p.id); return }
        if (p.form === "icon") {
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
        barDrop = { id: id, index: index, x: spots[n].x, y: spots[n].y }
    }
    function dropBar() {
        const d = barDrop
        barDrop = null
        shifts = ({})
        if (d) root.moveBarItem(d.id, d.index)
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
    function dragIcon(id, cell, t) {
        if (id !== root.toggleId && iconToForm(id, cell, t)) return
        toZone(id, "icon", center(cell, t, area), cell.height)
    }
    // c = centre of the dragged element (coordinates of area): slot in the nearest icon zone
    function toZone(id, source, c, ch) {
        let best = null, bd = 1e9
        for (let i = 0; i < zones.count; i++) {
            const z = zones.itemAt(i)
            if (!z || !z.visible || (id === root.toggleId && z.modelData.key !== "bar")) continue
            const o = z.mapToItem(area, 0, 0)
            const d = c.y < o.y ? o.y - c.y : Math.max(0, c.y - o.y - z.height)
            if (d < bd) { bd = d; best = z }
        }
        if (!best) return
        const g = best.grid, cols = g.perRow
        const cw = (g.width - (cols - 1) * gap) / cols
        const p = area.mapToItem(g, c.x, c.y)
        const others = best.items.filter(e => e.id !== id)
        const col = Math.max(0, Math.min(cols - 1, Math.floor(p.x / (cw + gap))))
        const n = Math.max(0, Math.min(others.length, Math.floor(Math.max(0, p.y) / (ch + gap)) * cols + col))
        const pos = k => Qt.point((k % cols) * (cw + gap), Math.floor(k / cols) * (ch + gap))
        const s = {}
        for (let i = 0; i < zones.count; i++) {
            const z = zones.itemAt(i)
            if (!z) continue
            z.items.filter(e => e.id !== id).forEach((e, k) => {
                const a = pos(z.items.findIndex(x => x.id === e.id)), b = pos(z === best && k >= n ? k + 1 : k)
                s["icon:" + e.id] = Qt.point(b.x - a.x, b.y - a.y)
            })
        }
        shifts = s
        const o = g.mapToItem(area, pos(n).x, pos(n).y)
        rect = Qt.rect(o.x, o.y, cw, ch)
        plan = { id: id, source: source, form: "icon", zone: best.modelData.key, index: n }
    }
}
