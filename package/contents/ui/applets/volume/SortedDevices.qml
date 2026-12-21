// SPDX-License-Identifier: GPL-3.0-or-later
// Plasmatile: sorts the devices of a list by the user's order (audioOrder, top = first).
// Devices that are not in the list keep their order and come last.
import QtQuick
import QtQml.Models

DelegateModel {
    id: dm

    property var order: []
    property bool sortable: false
    property bool busy: false

    function resort() {
        if (busy || !sortable) return
        busy = true
        const cur = []
        for (let i = 0; i < sorted.count; i++) cur.push({ name: sorted.get(i).model.Name, idx: i })
        const rank = n => { const k = order.indexOf(n); return k < 0 ? 1e6 : k }
        const want = cur.slice().sort((a, b) => (rank(a.name) - rank(b.name)) || (a.idx - b.idx)).map(x => x.name)
        const names = cur.map(x => x.name)
        for (let t = 0; t < want.length; t++) {
            const pos = names.indexOf(want[t])
            if (pos !== t) {
                sorted.move(pos, t)
                names.splice(t, 0, names.splice(pos, 1)[0])
            }
        }
        busy = false
    }

    onOrderChanged: resort()
    filterOnGroup: "sorted"
    groups: DelegateModelGroup {
        id: sorted
        name: "sorted"
        includeByDefault: true
        onChanged: dm.resort()
    }
}
