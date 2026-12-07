pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "."

Singleton {
    id: root
    property bool overviewOpen: false
    // Set by the IPC functions: cycle/cycleBack run with Super held (Alt-Tab
    // flow), open/toggle do not, so arrows should switch immediately
    property bool overviewSuperHeld: true
    // Workspace currently highlighted by keyboard selection (Tab/arrows); -1 = follow active workspace
    property int overviewSelectedWorkspaceId: -1

    // ===================== Spaces (Grok Bot 2026-12-08) =====================
    // Spaces = Hyprland workspaces 1..N. N (spaceCount) and the hidden list are
    // persisted in ~/.local/state/caelestia/spaces.json.
    readonly property string home: Quickshell.env("HOME")
    property int spaceCount: 3
    property var hiddenSpaces: []
    property int hoveredSpace: -1

    readonly property int activeSpace: Hyprland.focusedMonitor?.activeWorkspace?.id ?? 1
    // Space shown in the apps grid: keyboard selection, else the active one
    readonly property int shownSpace: overviewSelectedWorkspaceId >= 1 ? overviewSelectedWorkspaceId : (activeSpace >= 1 ? activeSpace : 1)

    readonly property var spaceIds: {
        let n = Math.max(1, spaceCount, activeSpace);
        const all = HyprlandData.windowList ?? [];
        for (const w of all) {
            const id = w.workspace?.id ?? 0;
            if (id > n) n = id;
            const o = minOrigin(w);
            if (o > n) n = o;
        }
        const out = [];
        for (let i = 1; i <= n; i++) out.push(i);
        return out;
    }

    function minOrigin(w) {
        if ((w.workspace?.name ?? "") !== "special:minimized") return -1;
        const tags = w.tags ?? [];
        for (let i = 0; i < tags.length; i++) {
            const m = /^minimized-from-(-?\d+)/.exec(String(tags[i]));
            if (m) return parseInt(m[1]);
        }
        return -2;
    }
    // Windows on a space: visible ones (recent first), then the ones minimized from it
    function windowsOf(id) {
        const all = HyprlandData.windowList ?? [];
        const vis = all.filter(w => (w.workspace?.id === id) && w.mapped !== false && !(w.hidden ?? false))
            .sort((a, b) => (a.focusHistoryID ?? 999) - (b.focusHistoryID ?? 999))
            .map(w => ({ address: w.address, w: w, minimized: false }));
        const mins = all.filter(w => minOrigin(w) === id).map(w => ({ address: w.address, w: w, minimized: true }));
        return vis.concat(mins);
    }
    function appsLabel(n) { return n + (n === 1 ? " app" : " apps"); }
    function isHidden(id) { return hiddenSpaces.indexOf(id) >= 0; }

    function toggleHidden(id) {
        if (id < 1) return;
        const h = hiddenSpaces.slice();
        const i = h.indexOf(id);
        if (i >= 0) h.splice(i, 1); else h.push(id);
        hiddenSpaces = h;
        save();
    }
    // Ctrl+H target: the hovered space tile, else the space shown in the grid
    function hideTarget() { return hoveredSpace >= 1 ? hoveredSpace : shownSpace; }

    function focusSpace(id) {
        Hyprland.dispatch(`hl.dsp.focus({workspace = '${id}'})`);
    }
    function createSpace() {
        const n = spaceIds.length + 1;
        spaceCount = n;
        save();
        overviewSelectedWorkspaceId = -1;
        focusSpace(n);
    }

    // Remove a space: close all of its apps (gracefully, so they can ask to save),
    // then shift the spaces after it down by one and go to a neighbour.
    property int removingSpace: -1
    function removeSpace(id) {
        if (spaceIds.length <= 1 || removingSpace > 0) return;
        removingSpace = id;
        overviewSelectedWorkspaceId = -1;
        const neighbour = id > 1 ? id - 1 : 2;
        focusSpace(neighbour);
        for (const e of windowsOf(id))
            Hyprland.dispatch(`hl.dsp.window.close({ window = 'address:${e.address}' })`);
        removeTimer.tries = 0;
        removeTimer.restart();
    }
    Timer {
        id: removeTimer
        property int tries: 0
        interval: 700
        repeat: false
        onTriggered: {
            const id = root.removingSpace;
            HyprlandData.updateWindowList();
            if (root.windowsOf(id).length > 0 && tries < 6) { tries++; restart(); return; }
            if (root.windowsOf(id).length > 0) {
                Quickshell.execDetached(["notify-send", "-a", "Spaces", "Space " + id + " not removed",
                    "Some apps there are still open (maybe asking to save). Close them, then press × again."]);
                root.removingSpace = -1;
                return;
            }
            const last = root.spaceIds.length;
            for (let k = id + 1; k <= last; k++) {
                for (const e of root.windowsOf(k)) {
                    const t = `window = 'address:${e.address}'`;
                    if (e.minimized) {
                        Hyprland.dispatch(`hl.dsp.window.tag({ tag = "-minimized-from-${k}", ${t} })`);
                        Hyprland.dispatch(`hl.dsp.window.tag({ tag = "+minimized-from-${k - 1}", ${t} })`);
                    } else {
                        Hyprland.dispatch(`hl.dsp.window.move({ workspace = "${k - 1}", follow = false, ${t} })`);
                    }
                }
            }
            root.hiddenSpaces = root.hiddenSpaces.filter(h => h !== id).map(h => h > id ? h - 1 : h);
            root.spaceCount = Math.max(1, last - 1);
            root.removingSpace = -1;
            root.save();
            root.focusSpace(Math.max(1, id - 1));
        }
    }

    function save() {
        stateFile.setText(JSON.stringify({ count: spaceCount, hidden: hiddenSpaces }) + "\n");
        barSyncTimer.restart();
    }
    FileView {
        id: stateFile
        path: root.home + "/.local/state/caelestia/spaces.json"
        printErrors: false
        onLoaded: {
            try {
                const j = JSON.parse(text());
                root.spaceCount = Math.max(1, j.count ?? 3);
                root.hiddenSpaces = j.hidden ?? [];
            } catch (e) {}
        }
    }
    // keep the bar in step when spaces appear/disappear (e.g. Super+5), debounced;
    // no write-back into spaceCount here (that caused a binding loop)
    property int syncedLength: -1
    onSpaceIdsChanged: barSyncTimer.restart()
    Timer {
        id: barSyncTimer
        interval: 400
        onTriggered: {
            const n = root.spaceIds.length;
            if (n === root.syncedLength) return;
            root.syncedLength = n;
            Quickshell.execDetached([root.home + "/.local/bin/caelestia-spaces-sync", String(n)]);
        }
    }

    // Click on a tile of the window grid (WindowGrid.qml): close the overview, then
    // focus the window, or restore it first when it was minimized.
    function activateWindow(address, minimized) {
        root.overviewOpen = false;
        root.pendingAddress = address;
        if (minimized) {
            Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/hypr-minimize", "restore", address]);
            return;
        }
        // wait for the overview's focus grab to release, or it hands focus back to the old window
        focusTimer.restart();
    }
    property string pendingAddress: ""
    Timer {
        id: focusTimer
        interval: 160
        repeat: false
        onTriggered: {
            const a = root.pendingAddress;
            Hyprland.dispatch(`hl.dsp.focus({window = 'address:${a}'})`);
            Hyprland.dispatch(`hl.dsp.window.alter_zorder({mode = "top", window = 'address:${a}'})`);
        }
    }
}
