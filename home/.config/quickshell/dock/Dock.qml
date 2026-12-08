import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets

PanelWindow {
    id: win

    property var shell: null

    // Window is only as wide as the dock (+ small pad), centered at the bottom, so the
    // layer surface / hover zone is the dock width, not the full screen (2026-12-08).
    anchors { bottom: true }
    implicitWidth: Math.ceil(dockBox.width + hotPad * 2)
    implicitHeight: 360
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "caelestia-dock"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // ---------- geometry / style ----------
    readonly property int iconSize: 42
    readonly property int slotW: 54
    readonly property int dockH: 66
    readonly property int bottomGap: 8
    readonly property int hotPad: 12   // extra hover margin on each side of the dock
    readonly property real hotWidth: Math.min(width, dockBox.width + hotPad * 2)
    FileView {
        id: dockWidthWriter
        path: Quickshell.env("HOME") + "/.local/state/caelestia/dock-width"
    }
    Timer {
        id: dockWidthTimer
        interval: 250
        onTriggered: dockWidthWriter.setText(String(Math.round(win.hotWidth)))
    }
    onHotWidthChanged: dockWidthTimer.restart()
    function c(key, a, fb) { return win.shell ? win.shell.col(key, a, fb) : Qt.rgba(0.1, 0.1, 0.1, a === undefined ? 1 : a); }

    // ---------- workspace + model ----------
    readonly property var hmon: Hyprland.monitorFor(screen)
    readonly property int wsId: (shell && shell.forcedWorkspace > 0) ? shell.forcedWorkspace
        : (hmon && hmon.activeWorkspace ? hmon.activeWorkspace.id : -1)
    property int rev: 0

    Timer {
        id: refreshTimer
        interval: 120
        onTriggered: { Hyprland.refreshToplevels(); win.rev++; settleTimer.restart(); }
    }
    // Tags (minimize) can land a moment after the move event; look again.
    Timer { id: settleTimer; interval: 350; onTriggered: { Hyprland.refreshToplevels(); win.rev++; } }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            const n = event ? String(event.name) : "";
            if (/^(openwindow|closewindow|movewindow|movewindowv2|windowtitle|windowtitlev2|workspace|workspacev2|focusedmon|focusedmonv2|activewindow|activewindowv2|changefloatingmode|fullscreen|configreloaded|minimized|urgent)$/.test(n))
                refreshTimer.restart();
        }
    }
    Component.onCompleted: { Hyprland.refreshToplevels(); rev++; dockWidthTimer.restart(); }

    function normAddr(a) {
        let s = String(a || "").trim();
        if (s && s.indexOf("0x") !== 0) s = "0x" + s;
        return s;
    }

    function entryFor(appId) {
        if (!appId) return null;
        const lc = appId.toLowerCase();
        return DesktopEntries.byId(appId)
            || DesktopEntries.applications.values.find(e => (e.startupClass || "").toLowerCase() === lc)
            || DesktopEntries.heuristicLookup(appId) || null;
    }

    // Open apps of this workspace (and windows minimized from it), grouped by app.
    readonly property var openApps: {
        const _r = rev;
        const _n = DesktopEntries.applications.values.length;
        const ws = wsId;
        const tls = Hyprland.toplevels.values;
        const active = Hyprland.activeToplevel;
        const groups = {};
        const order = [];
        for (let i = 0; i < tls.length; i++) {
            const t = tls[i];
            const ipc = t.lastIpcObject || {};
            const wsObj = t.workspace;
            const wsName = wsObj ? String(wsObj.name) : String((ipc.workspace && ipc.workspace.name) || "");
            const wid = wsObj ? wsObj.id : ((ipc.workspace && ipc.workspace.id !== undefined) ? ipc.workspace.id : -999);
            let minimized = false, fromWs = -1, tag = "";
            const tags = ipc.tags || [];
            for (let k = 0; k < tags.length; k++) {
                const m = /minimized-from-(-?\d+)/.exec(String(tags[k]));
                if (m) { fromWs = parseInt(m[1]); tag = String(tags[k]).replace(/\*$/, ""); }
            }
            if (wsName === "special:minimized") {
                minimized = true;
                if (fromWs > 0 && fromWs !== ws) continue;
            } else if (wid !== ws) {
                continue;
            }
            const wl = t.wayland;
            if (wl && wl.parent && !minimized) continue; // dialogs ride with their parent
            const appId = (wl && wl.appId) ? wl.appId : String(ipc.class || "");
            if (!appId) continue;
            const entry = entryFor(appId);
            const key = entry ? entry.id : appId;
            if (!groups[key]) {
                groups[key] = {
                    key: key, entry: entry,
                    name: entry ? entry.name : appId,
                    icon: entry && entry.icon ? entry.icon : appId,
                    windows: [], focused: false, allMinimized: true
                };
                order.push(key);
            }
            const isActive = !minimized && (t === active || t.activated === true);
            const size = ipc.size || [16, 9];
            groups[key].windows.push({
                tl: t, address: normAddr(t.address || ipc.address),
                title: String((wl && wl.title) || t.title || ipc.title || appId),
                minimized: minimized, fromWs: fromWs, tag: tag, active: isActive,
                aspect: (size[0] > 0 && size[1] > 0) ? size[0] / size[1] : 16 / 9
            });
            if (isActive) groups[key].focused = true;
            if (!minimized) groups[key].allMinimized = false;
        }
        return order.map(k => groups[k]);
    }

    readonly property var pinnedApps: {
        const _n = DesktopEntries.applications.values.length;
        const open = {};
        for (const a of openApps) open[a.key] = true;
        const out = [];
        const pins = shell ? shell.pins : [];
        for (const id0 of pins) {
            const id = id0.replace(/\.desktop$/, "");
            const e = DesktopEntries.byId(id) || DesktopEntries.heuristicLookup(id);
            if (!e) continue;
            if (open[e.id] || open[id]) continue;
            out.push({ key: e.id, entry: e, name: e.name, icon: e.icon || id, windows: [], focused: false, allMinimized: false });
        }
        return out;
    }

    function isPinned(key) {
        if (!shell) return false;
        return shell.pins.some(p => p.replace(/\.desktop$/, "") === key);
    }
    function togglePin(app) {
        if (!shell) return;
        if (isPinned(app.key)) shell.setPins(shell.pins.filter(p => p.replace(/\.desktop$/, "") !== app.key));
        else shell.setPins(shell.pins.concat([app.key]));
    }

    // ---------- actions ----------
    function dispatch(s) { Hyprland.dispatch(s); }

    // Clicking the dock while something is fullscreen/maximized on this workspace:
    // take every such window out of fullscreen first (added 2026-12-08).
    function unfullscreenWorkspace() {
        const ws = wsId;
        const tls = Hyprland.toplevels.values;
        for (let i = 0; i < tls.length; i++) {
            const t = tls[i];
            const ipc = t.lastIpcObject || {};
            const wid = t.workspace ? t.workspace.id : ((ipc.workspace && ipc.workspace.id !== undefined) ? ipc.workspace.id : -999);
            if (wid !== ws) continue;
            const fs = Number(ipc.fullscreen || 0);
            if (fs === 0) continue;
            const addr = normAddr(t.address || ipc.address);
            if (!/^0x[0-9a-fA-F]+$/.test(addr)) continue;
            dispatch('hl.dsp.window.fullscreen_state({ internal = 0, client = 0, action = "set", window = "address:' + addr + '" })');
        }
    }

    function launch(app) {
        if (!app) return;
        unfullscreenWorkspace();
        if (app.entry && /^[A-Za-z0-9._-]+$/.test(app.entry.id)) {
            dispatch('hl.dsp.exec_cmd("gtk-launch ' + app.entry.id + '")');
        } else if (app.entry) {
            app.entry.execute();
        }
    }

    function focusWindow(w) {
        if (!w) return;
        unfullscreenWorkspace();
        const target = 'window = "address:' + w.address + '"';
        if (!/^0x[0-9a-fA-F]+$/.test(w.address)) {
            if (w.tl && w.tl.wayland) w.tl.wayland.activate();
            return;
        }
        if (w.minimized) {
            const dest = w.fromWs > 0 ? w.fromWs : wsId;
            dispatch('hl.dsp.window.move({ workspace = "' + dest + '", follow = false, ' + target + ' })');
            if (w.tag) dispatch('hl.dsp.window.tag({ tag = "-' + w.tag + '", ' + target + ' })');
        }
        dispatch('hl.dsp.focus({ ' + target + ' })');
        dispatch('hl.dsp.window.alter_zorder({ mode = "top", ' + target + ' })');
        refreshTimer.restart();
    }

    function activateApp(app) {
        const ws = app.windows;
        if (!ws.length) { launch(app); return; }
        // Visible windows first, then minimized; cycle past the focused one.
        const order = ws.map((w, i) => i).sort((a, b) => (ws[a].minimized - ws[b].minimized) || (a - b));
        let pick = order[0];
        for (let i = 0; i < order.length; i++)
            if (ws[order[i]].active) { pick = order[(i + 1) % order.length]; break; }
        focusWindow(ws[pick]);
    }

    function closeWindow(w) {
        if (w && w.tl && w.tl.wayland) w.tl.wayland.close();
        else if (w) dispatch('hl.dsp.window.close({ window = "address:' + w.address + '" })');
        refreshTimer.restart();
    }

    // ---------- reveal / hide ----------
    property bool revealed: false
    readonly property bool anyHover: triggerHover.hovered || dockHover.hovered || popupHover.hovered
    readonly property bool shown: revealed || (shell && shell.forceReveal)
    onAnyHoverChanged: {
        if (anyHover) { hideTimer.stop(); revealed = true; }
        else hideTimer.restart();
    }
    Timer {
        id: hideTimer
        interval: 550
        onTriggered: if (!win.anyHover && win.popupMode !== "menu") { win.revealed = false; win.popupMode = ""; }
    }
    // Close an open menu if the pointer leaves for long enough.
    Timer {
        id: menuTimer
        interval: 1600
        running: win.popupMode === "menu" && !win.anyHover
        onTriggered: { win.popupMode = ""; hideTimer.restart(); }
    }

    // ---------- popup (previews / menu / tooltip) ----------
    property var popupApp: null
    property string popupMode: ""      // "", "preview", "menu", "tip"
    property real popupCenterX: 0
    property var pendingApp: null
    property real pendingX: 0
    property bool pendingOpen: false
    property bool iconHovered: false

    function hoverIcon(item, app, isOpen) {
        iconHovered = true;
        closePopupTimer.stop();
        pendingApp = app;
        pendingX = item.mapToItem(win.contentItem, item.width / 2, 0).x;
        pendingOpen = isOpen;
        if (popupMode === "menu") return;
        if (popupMode !== "") showPending(); else openPopupTimer.restart();
    }
    function leaveIcon() {
        iconHovered = false;
        openPopupTimer.stop();
        if (popupMode !== "menu") closePopupTimer.restart();
    }
    function showPending() {
        if (!pendingApp) return;
        popupApp = pendingApp;
        popupCenterX = pendingX;
        popupMode = pendingOpen ? "preview" : "tip";
    }
    function openMenu(item, app, isOpen) {
        openPopupTimer.stop();
        popupApp = app;
        popupCenterX = item.mapToItem(win.contentItem, item.width / 2, 0).x;
        popupMode = "menu";
    }
    Timer { id: openPopupTimer; interval: 260; onTriggered: win.showPending() }
    Timer {
        id: closePopupTimer
        interval: 320
        onTriggered: if (!win.iconHovered && !popupHover.hovered && win.popupMode !== "menu") win.popupMode = "";
    }
    // Keep the shown preview in sync with the live model (titles, closes).
    onOpenAppsChanged: {
        if (!popupApp || popupMode === "") return;
        const list = openApps.concat(pinnedApps);
        const fresh = list.find(a => a.key === popupApp.key);
        if (!fresh || (popupMode === "preview" && fresh.windows.length === 0)) { popupMode = ""; return; }
        popupApp = fresh;
    }
    // Test hook: qs -c dock ipc call dock preview <key>
    Connections {
        target: win.shell
        function onForcePreviewKeyChanged() {
            const k = win.shell.forcePreviewKey;
            if (!k) { win.popupMode = ""; return; }
            for (let i = 0; i < openRepeater.count; i++) {
                const it = openRepeater.itemAt(i);
                if (it && (it.app.key === k || String(it.app.name).toLowerCase().indexOf(k.toLowerCase()) >= 0)) { win.hoverIcon(it, it.app, true); win.showPending(); return; }
            }
        }
    }

    // ---------- input mask ----------
    mask: Region {
        item: maskDock
        Region { item: maskPopup }
    }
    Item {
        id: maskDock
        // Only the dock's own horizontal span (centered), not the full screen width.
        x: Math.max(0, dockBox.x - win.hotPad)
        width: Math.min(win.width, dockBox.width + win.hotPad * 2)
        y: win.shown ? dockBox.y : win.height - 16
        height: win.shown ? (win.height - dockBox.y) : 16
    }
    Item {
        id: maskPopup
        x: popup.x; y: popup.y
        width: popup.visible ? popup.width : 0
        height: popup.visible ? popup.height + 12 : 0
    }

    // Hot edge at the bottom, as wide as the dock.
    Item {
        id: trigger
        x: Math.max(0, dockBox.x - win.hotPad); width: Math.min(win.width, dockBox.width + win.hotPad * 2)
        anchors.bottom: parent.bottom
        height: win.shown ? (win.height - dockBox.y) : 16
        HoverHandler { id: triggerHover }
    }

    // ---------- dock ----------
    component DockIcon: Item {
        id: slot
        property var app
        property bool isOpen: false
        width: win.slotW
        height: win.dockH - 8
        readonly property bool hov: ma.containsMouse

        IconImage {
            id: ico
            anchors.horizontalCenter: parent.horizontalCenter
            y: 6 - (slot.hov ? 3 : 0)
            implicitSize: win.iconSize
            source: Quickshell.iconPath(slot.app ? slot.app.icon : "", "application-x-executable")
            opacity: slot.app && slot.app.allMinimized ? 0.45 : 1
            scale: slot.hov ? 1.12 : 1
            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }

        // Running indicator: long dash for the focused app, small dash otherwise.
        Rectangle {
            visible: slot.isOpen
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 3
            height: slot.app && slot.app.focused ? 4 : 3
            width: !slot.app ? 0 : slot.app.focused ? 22 : (slot.app.windows.length > 1 ? 10 : 5)
            radius: height / 2
            color: slot.app && slot.app.allMinimized ? "transparent"
                 : slot.app && slot.app.focused ? win.c("primary", 1) : win.c("onSurfaceVariant", 0.85)
            border.width: slot.app && slot.app.allMinimized ? 1 : 0
            border.color: win.c("onSurfaceVariant", 0.8)
            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        }

        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            onEntered: win.hoverIcon(slot, slot.app, slot.isOpen)
            onExited: win.leaveIcon()
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) { win.openMenu(slot, slot.app, slot.isOpen); return; }
                win.popupMode = "";
                if (mouse.button === Qt.MiddleButton || !slot.isOpen) win.launch(slot.app);
                else win.activateApp(slot.app);
            }
        }
    }

    Item {
        id: dockBox
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: win.bottomGap
        width: Math.max(row.implicitWidth + 20, 120)
        height: win.dockH
        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        transform: Translate {
            y: win.shown ? 0 : win.dockH + win.bottomGap + 6
            Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        }

        HoverHandler { id: dockHover }

        Rectangle {
            anchors.fill: parent
            radius: 22
            color: win.c("surface", 0.62)
            border.width: 1
            border.color: win.c("primary", 0.32)
        }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 2

            Repeater {
                model: win.pinnedApps
                DockIcon { required property var modelData; app: modelData; isOpen: false }
            }
            Item {
                visible: win.pinnedApps.length > 0 && win.openApps.length > 0
                width: 13; height: win.dockH - 8
                Rectangle {
                    anchors.centerIn: parent
                    width: 2; height: 34; radius: 1
                    color: win.c("outline", 0.55)
                }
            }
            Repeater {
                id: openRepeater
                model: win.openApps
                DockIcon { required property var modelData; app: modelData; isOpen: true }
            }
        }
    }

    // ---------- popup ----------
    Item {
        id: popup
        visible: win.shown && win.popupMode !== "" && win.popupApp !== null
        readonly property int maxW: win.width - 24
        width: Math.min(content.implicitWidth + 20, maxW)
        height: content.implicitHeight + 20
        x: Math.max(12, Math.min(win.popupCenterX - width / 2, win.width - width - 12))
        y: dockBox.y - height - 10
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }

        HoverHandler { id: popupHover; onHoveredChanged: if (!hovered && win.popupMode !== "menu") closePopupTimer.restart() }

        Rectangle {
            anchors.fill: parent
            radius: 16
            color: win.c("surface", 0.80)
            border.width: 1
            border.color: win.c("primary", 0.30)
        }

        Item {
            id: content
            x: 10; y: 10
            implicitWidth: win.popupMode === "preview" ? previews.implicitWidth
                         : win.popupMode === "menu" ? menu.implicitWidth : tip.implicitWidth
            implicitHeight: win.popupMode === "preview" ? previews.implicitHeight
                          : win.popupMode === "menu" ? menu.implicitHeight : tip.implicitHeight

            Text {
                id: tip
                visible: win.popupMode === "tip"
                text: win.popupApp ? win.popupApp.name : ""
                color: win.c("onSurface", 1)
                font.pixelSize: 13
                font.family: "Inter"
                leftPadding: 4; rightPadding: 4
            }

            // Omarchy-style row of live window "slides".
            Column {
                id: previews
                visible: win.popupMode === "preview"
                spacing: 8
                readonly property var wins: win.popupApp ? win.popupApp.windows : []
                readonly property real cardW: Math.min(232, (popup.maxW - 20 - (wins.length - 1) * 10) / Math.max(1, wins.length))
                readonly property real thumbH: Math.round(cardW * 0.56)

                Text {
                    text: win.popupApp ? win.popupApp.name + (previews.wins.length > 1 ? "  ·  " + previews.wins.length + " windows" : "") : ""
                    color: win.c("onSurfaceVariant", 1)
                    font.pixelSize: 12
                    font.family: "Inter"
                    font.weight: Font.Medium
                    leftPadding: 2
                }

                Row {
                    spacing: 10
                    Repeater {
                        model: previews.visible ? previews.wins : []
                        Rectangle {
                            id: card
                            required property var modelData
                            width: previews.cardW
                            height: previews.thumbH + 34
                            radius: 12
                            color: cardMa.containsMouse ? win.c("primary", 0.18) : win.c("surfaceContainerHigh", 0.75)
                            border.width: card.modelData.active ? 2 : 1
                            border.color: card.modelData.active ? win.c("primary", 0.9) : win.c("outlineVariant", 0.7)

                            Item {
                                id: thumb
                                x: 6; y: 6
                                width: card.width - 12
                                height: previews.thumbH
                                clip: true

                                Rectangle { anchors.fill: parent; radius: 8; color: win.c("surfaceContainerLowest", 0.6) }
                                IconImage {
                                    anchors.centerIn: parent
                                    implicitSize: 44
                                    opacity: 0.55
                                    source: Quickshell.iconPath(win.popupApp ? win.popupApp.icon : "", "application-x-executable")
                                }
                                ScreencopyView {
                                    id: shot
                                    readonly property real a: card.modelData.aspect || 1.6
                                    anchors.centerIn: parent
                                    width: Math.min(parent.width, parent.height * a)
                                    height: Math.min(parent.height, parent.width / a)
                                    captureSource: (popup.visible && win.popupMode === "preview" && card.modelData.tl) ? card.modelData.tl.wayland : null
                                    live: true
                                    paintCursor: false
                                }
                                Rectangle {
                                    visible: card.modelData.minimized
                                    anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 6
                                    width: minText.implicitWidth + 12; height: 18; radius: 9
                                    color: win.c("surface", 0.85)
                                    Text { id: minText; anchors.centerIn: parent; text: "Minimized"; font.pixelSize: 10; font.family: "Inter"; color: win.c("onSurface", 1) }
                                }
                            }

                            Text {
                                anchors.left: parent.left; anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: 8; anchors.rightMargin: 8; anchors.bottomMargin: 7
                                text: card.modelData.title
                                elide: Text.ElideRight
                                color: win.c("onSurface", 1)
                                font.pixelSize: 12
                                font.family: "Inter"
                            }

                            MouseArea {
                                id: cardMa
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                onClicked: mouse => {
                                    if (mouse.button === Qt.MiddleButton) { win.closeWindow(card.modelData); return; }
                                    win.popupMode = "";
                                    win.focusWindow(card.modelData);
                                }
                            }

                            // Close (X) — shown on hover.
                            Rectangle {
                                visible: cardMa.containsMouse || closeMa.containsMouse
                                anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 10
                                width: 22; height: 22; radius: 11
                                color: closeMa.containsMouse ? win.c("error", 0.95, "e06c75") : win.c("surface", 0.85)
                                Text {
                                    anchors.centerIn: parent
                                    text: "✕"
                                    font.pixelSize: 11
                                    color: closeMa.containsMouse ? win.c("onError", 1, "ffffff") : win.c("onSurface", 1)
                                }
                                MouseArea {
                                    id: closeMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: win.closeWindow(card.modelData)
                                }
                            }
                        }
                    }
                }
            }

            // Right-click menu.
            Column {
                id: menu
                visible: win.popupMode === "menu"
                spacing: 2
                width: 190
                readonly property var app: win.popupApp

                component MenuItem: Rectangle {
                    id: mi
                    property string label
                    signal activated
                    width: 190; height: 30; radius: 8
                    color: miMa.containsMouse ? win.c("primary", 0.20) : "transparent"
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 10
                        text: mi.label
                        color: win.c("onSurface", 1)
                        font.pixelSize: 13
                        font.family: "Inter"
                    }
                    MouseArea { id: miMa; anchors.fill: parent; hoverEnabled: true; onClicked: { mi.activated(); win.popupMode = ""; } }
                }

                Text {
                    text: menu.app ? menu.app.name : ""
                    color: win.c("onSurfaceVariant", 1)
                    font.pixelSize: 11; font.family: "Inter"; font.weight: Font.Medium
                    leftPadding: 10; bottomPadding: 4; topPadding: 2
                }
                MenuItem {
                    visible: !!(menu.app && menu.app.entry)
                    label: menu.app && menu.app.windows.length ? "New window" : "Open"
                    onActivated: win.launch(menu.app)
                }
                // App-provided actions from its .desktop file (e.g. Chrome/Brave "New Incognito Window").
                Repeater {
                    model: menu.app && menu.app.entry && menu.app.entry.actions ? menu.app.entry.actions : []
                    MenuItem {
                        required property var modelData
                        visible: !!modelData && modelData.name !== "New Window"
                        label: modelData ? modelData.name : ""
                        onActivated: modelData.execute()
                    }
                }
                Rectangle {
                    visible: !!(menu.app && menu.app.entry && menu.app.entry.actions && menu.app.entry.actions.length)
                    width: 170; height: 1; x: 10
                    color: win.c("outlineVariant", 0.6)
                }
                MenuItem {
                    visible: !!(menu.app && menu.app.entry)
                    label: menu.app && win.isPinned(menu.app.key) ? "Unpin from dock" : "Pin to dock"
                    onActivated: win.togglePin(menu.app)
                }
                MenuItem {
                    visible: !!(menu.app && menu.app.windows.length)
                    label: menu.app && menu.app.windows.length > 1 ? "Close " + menu.app.windows.length + " windows" : "Close window"
                    onActivated: { const ws = menu.app.windows.slice(); for (const w of ws) win.closeWindow(w); }
                }
            }
        }
    }
}
