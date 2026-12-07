// Caelestia per-workspace dock (replaces nwg-dock-hyprland).
// Pinned launchers | separator | apps open on this monitor's current workspace.
// Hovering an open app shows live window previews (Omarchy-style "slides").
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

ShellRoot {
    id: root

    readonly property string home: Quickshell.env("HOME")
    property var colours: ({})
    property var pins: []
    // Debug/test override: when > 0 every dock shows this workspace instead.
    property int forcedWorkspace: -1
    property bool forceReveal: false
    property string forcePreviewKey: ""

    function col(key, alpha, fallback) {
        const h = colours[key] || fallback || "888888";
        const r = parseInt(h.substr(0, 2), 16) / 255;
        const g = parseInt(h.substr(2, 2), 16) / 255;
        const b = parseInt(h.substr(4, 2), 16) / 255;
        return Qt.rgba(r, g, b, alpha === undefined ? 1 : alpha);
    }

    function setPins(list) {
        pins = list;
        pinFile.setText(list.join("\n") + "\n");
    }

    FileView {
        id: schemeFile
        path: root.home + "/.local/state/caelestia/scheme.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { root.colours = JSON.parse(text()).colours || {}; } catch (e) {}
        }
    }

    FileView {
        id: pinFile
        path: root.home + "/.cache/nwg-dock-pinned"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            root.pins = text().split("\n").map(s => s.trim()).filter(s => s.length > 0);
        }
    }

    IpcHandler {
        target: "dock"
        function reveal(): void { root.forceReveal = true; }
        function hide(): void { root.forceReveal = false; root.forcePreviewKey = ""; }
        function workspace(id: int): void { root.forcedWorkspace = id; }
        function preview(key: string): void { root.forceReveal = true; root.forcePreviewKey = key; }
        function dump(): string {
            return JSON.stringify(Hyprland.toplevels.values.map(t => ({
                a: t.address, ws: t.workspace ? [t.workspace.id, t.workspace.name] : null,
                app: t.wayland ? t.wayland.appId : null, ipcws: t.lastIpcObject && t.lastIpcObject.workspace,
                tags: t.lastIpcObject && t.lastIpcObject.tags })));
        }
        function lookup(id: string): string {
            const e = DesktopEntries.heuristicLookup(id);
            return e ? (e.id + " | " + e.name + " | " + e.icon) : "null";
        }
        function state(): string { return JSON.stringify({ pins: root.pins, forced: root.forcedWorkspace }); }
    }

    Variants {
        model: Quickshell.screens
        Dock {
            required property var modelData
            screen: modelData
            shell: root
        }
    }
}
