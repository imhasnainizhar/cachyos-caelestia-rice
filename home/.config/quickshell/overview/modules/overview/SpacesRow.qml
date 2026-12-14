import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../common"
import "../../common/functions"
import "../../common/widgets"
import "../../services"

// Spaces overview (Grok Bot 2026-12-08, drag/preview rework 2026-12-14): row of spaces along
// the bottom. Scrolls sideways on overflow. Each slate: "Space N", then
//   - previews shown (default): a mini screen with live previews of the space's open apps
//   - previews hidden (Ctrl+H):  the space's app ICONS only, no previews
// and "n apps". Drag a slate onto another slate to re-order spaces; drop an app (dragged from
// the apps box above) onto a slate to move it there, or onto "+" to move it to a new space.
// × closes all apps of a space and removes it.
Item {
    id: root
    required property var panelWindow
    property real maxWidth: 1600
    readonly property int tileW: 236
    readonly property int tileH: 156
    readonly property int gap: 12
    readonly property int pad: 14
    readonly property real screenW: panelWindow?.screen?.width ?? 1920
    readonly property real screenH: panelWindow?.screen?.height ?? 1200

    implicitHeight: tileH + pad * 2
    implicitWidth: Math.min(maxWidth, rowContent.implicitWidth + pad * 2)

    Component.onCompleted: GlobalStates.spacesRow = root

    // hit test in scene coordinates: space id under (sx, sy), spaceIds.length + 1 for "+"
    // (only when allowPlus), -1 for none
    function spaceAt(sx, sy, allowPlus) {
        const f = flick.mapFromItem(null, sx, sy);   // only the visible (unscrolled) part counts
        if (f.x < 0 || f.y < 0 || f.x > flick.width || f.y > flick.height) return -1;
        for (let i = 0; i < rep.count; i++) {
            const it = rep.itemAt(i);
            if (!it) continue;
            const p = it.mapFromItem(null, sx, sy);
            if (p.x >= 0 && p.y >= 0 && p.x <= it.width && p.y <= it.height) return it.sid;
        }
        if (allowPlus) {
            const p = plusTile.mapFromItem(null, sx, sy);
            if (p.x >= 0 && p.y >= 0 && p.x <= plusTile.width && p.y <= plusTile.height) return GlobalStates.spaceIds.length + 1;
        }
        return -1;
    }

    function toplevelFor(address) {
        const vals = ToplevelManager.toplevels.values;
        for (let i = 0; i < vals.length; i++) {
            if ((vals[i].HyprlandToplevel ? "0x" + vals[i].HyprlandToplevel.address : "") === address) return vals[i];
        }
        return null;
    }
    function iconFor(cls) {
        const entry = DesktopEntries.heuristicLookup(cls);
        const name = (entry?.icon ?? "").toString().replace(/^image:\/\/icon\//, "").split("?")[0].trim();
        return name.length > 0 ? Quickshell.iconPath(name, "image-missing") : Quickshell.iconPath("application-x-executable", "image-missing");
    }

    Rectangle {
        anchors.fill: parent
        radius: 22
        color: ColorUtils.applyAlpha(Appearance.colors.colLayer0, 0.92)
        border.width: 1
        border.color: Appearance.colors.colLayer0Border
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
    }

    Flickable {
        id: flick
        anchors.fill: parent
        anchors.margins: root.pad
        clip: true
        interactive: !GlobalStates.dragActive
        contentWidth: rowContent.implicitWidth
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.horizontal: ScrollBar { policy: flick.contentWidth > flick.width ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }
        WheelHandler {
            onWheel: ev => {
                const d = ev.angleDelta.y !== 0 ? ev.angleDelta.y : ev.angleDelta.x;
                flick.contentX = Math.max(0, Math.min(flick.contentWidth - flick.width, flick.contentX - d));
            }
        }

        Row {
            id: rowContent
            spacing: root.gap
            height: flick.height

            Repeater {
                id: rep
                model: GlobalStates.spaceIds
                delegate: Item {
                    id: sp
                    required property int modelData
                    readonly property int sid: modelData
                    readonly property bool iconsOnly: GlobalStates.previewsHidden
                    readonly property var wins: { HyprlandData.windowList; return GlobalStates.windowsOf(sid); }
                    readonly property var visWins: wins.filter(e => !e.minimized)
                    readonly property bool isActive: GlobalStates.activeSpace === sid
                    readonly property bool isShown: GlobalStates.shownSpace === sid
                    readonly property bool isDropTarget: GlobalStates.dragActive && GlobalStates.dragTarget === sid
                    readonly property bool beingDragged: GlobalStates.dragActive && GlobalStates.dragKind === "space" && GlobalStates.dragSpace === sid
                    property bool hovered: hover.hovered
                    width: root.tileW
                    height: root.tileH
                    opacity: beingDragged ? 0.45 : 1
                    onHoveredChanged: GlobalStates.hoveredSpace = hovered ? sid : (GlobalStates.hoveredSpace === sid ? -1 : GlobalStates.hoveredSpace)
                    HoverHandler { id: hover }

                    Rectangle {
                        id: card
                        anchors.fill: parent
                        radius: 16
                        color: sp.isDropTarget ? Appearance.colors.colLayer2Hover : (sp.hovered ? Appearance.colors.colLayer2Hover : Appearance.colors.colLayer2)
                        border.width: sp.isDropTarget ? 3 : (sp.isShown ? 2 : 1)
                        border.color: sp.isDropTarget ? Appearance.colors.colSecondary : (sp.isShown ? Appearance.colors.colPrimary : Appearance.colors.colLayer2Border)

                        StyledText {
                            id: title
                            anchors { left: parent.left; top: parent.top; margins: 10 }
                            text: "Space " + sp.sid
                            font.pixelSize: Appearance.font.pixelSize.small
                            font.weight: sp.isActive ? Font.Bold : Font.Normal
                            color: sp.isActive ? Appearance.colors.colPrimary : Appearance.colors.colOnLayer2
                        }

                        // ---- previews shown: mini screen with live window previews
                        Item {
                            id: mini
                            visible: !sp.iconsOnly
                            anchors { left: parent.left; right: parent.right; top: title.bottom; bottom: footer.top; leftMargin: 10; rightMargin: 10; topMargin: 6; bottomMargin: 6 }
                            readonly property real sc: Math.min(width / root.screenW, height / root.screenH)
                            readonly property real sw: root.screenW * sc
                            readonly property real sh: root.screenH * sc
                            Rectangle {
                                id: screenRect
                                x: (mini.width - mini.sw) / 2
                                y: (mini.height - mini.sh) / 2
                                width: mini.sw
                                height: mini.sh
                                radius: 6
                                color: ColorUtils.applyAlpha(Appearance.colors.colLayer0, 0.6)
                                clip: true
                                Repeater {
                                    model: sp.iconsOnly ? [] : sp.visWins.slice().reverse()   // most recent on top
                                    delegate: Item {
                                        required property var modelData
                                        readonly property var w: modelData.w
                                        readonly property var tl: { ToplevelManager.toplevels.values; return root.toplevelFor(w.address); }
                                        readonly property bool full: (w.fullscreen ?? 0) > 0
                                        x: full ? 0 : Math.max(0, ((w.at?.[0] ?? 0)) * mini.sc)
                                        y: full ? 0 : Math.max(0, ((w.at?.[1] ?? 0)) * mini.sc)
                                        width: full ? screenRect.width : Math.max(8, (w.size?.[0] ?? 100) * mini.sc)
                                        height: full ? screenRect.height : Math.max(6, (w.size?.[1] ?? 100) * mini.sc)
                                        ScreencopyView {
                                            id: shot
                                            anchors.fill: parent
                                            visible: parent.tl !== null && hasContent
                                            captureSource: parent.tl
                                            live: GlobalStates.overviewOpen
                                        }
                                        Rectangle {
                                            anchors.fill: parent
                                            visible: !shot.visible
                                            color: Appearance.colors.colLayer1
                                            border.width: 1
                                            border.color: Appearance.colors.colLayer2Border
                                            Image {
                                                anchors.centerIn: parent
                                                source: root.iconFor(w.class)
                                                width: Math.min(22, parent.height - 2); height: width
                                                sourceSize: Qt.size(22, 22)
                                            }
                                        }
                                    }
                                }
                                StyledText {
                                    visible: sp.visWins.length === 0
                                    anchors.centerIn: parent
                                    text: sp.wins.length > 0 ? "All minimized" : "Empty"
                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                    color: Appearance.colors.colOnLayer1Inactive
                                }
                            }
                        }

                        // ---- previews hidden (Ctrl+H): icons only, centred, "+N" when too many
                        Grid {
                            id: icons
                            visible: sp.iconsOnly && sp.wins.length > 0
                            anchors { left: parent.left; right: parent.right; top: title.bottom; bottom: footer.top; leftMargin: 10; rightMargin: 10; topMargin: 6; bottomMargin: 4 }
                            readonly property int maxSlots: 10
                            readonly property int shown: sp.wins.length > maxSlots ? maxSlots - 1 : sp.wins.length
                            readonly property int extra: sp.wins.length - shown
                            readonly property int cols: Math.max(1, Math.floor((width + columnSpacing) / (34 + columnSpacing)))
                            columns: Math.max(1, Math.min(cols, shown + (extra > 0 ? 1 : 0)))
                            spacing: 6
                            transform: Translate {
                                x: Math.max(0, (icons.width - icons.implicitWidth) / 2)
                                y: Math.max(0, (icons.height - icons.implicitHeight) / 2)
                            }
                            Repeater {
                                model: sp.iconsOnly ? sp.wins.slice(0, icons.shown) : []
                                delegate: Image {
                                    required property var modelData
                                    source: root.iconFor(modelData.w.class)
                                    width: 34; height: 34
                                    sourceSize: Qt.size(34, 34)
                                    opacity: modelData.minimized ? 0.4 : 1
                                }
                            }
                            Rectangle {
                                visible: icons.extra > 0
                                width: 34; height: 34; radius: 17
                                color: Appearance.colors.colLayer0
                                StyledText {
                                    anchors.centerIn: parent
                                    text: "+" + icons.extra
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    color: Appearance.colors.colOnLayer0
                                }
                            }
                        }
                        StyledText {
                            visible: sp.iconsOnly && sp.wins.length === 0
                            anchors.centerIn: parent
                            text: "Empty"
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: Appearance.colors.colOnLayer1Inactive
                        }

                        StyledText {
                            id: footer
                            anchors { left: parent.left; bottom: parent.bottom; margins: 10 }
                            text: GlobalStates.appsLabel(sp.wins.length)
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: Appearance.colors.colOnLayer1
                        }

                        // click = go to the space; drag = re-order spaces
                        MouseArea {
                            id: tileMa
                            anchors.fill: parent
                            cursorShape: GlobalStates.dragActive ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                            preventStealing: true
                            property point start
                            property bool dragging: false
                            onPressed: mouse => { start = Qt.point(mouse.x, mouse.y); dragging = false; }
                            onPositionChanged: mouse => {
                                if (!pressed) return;
                                const p = mapToItem(null, mouse.x, mouse.y);
                                if (!dragging && Math.hypot(mouse.x - start.x, mouse.y - start.y) > 10) {
                                    dragging = true;
                                    GlobalStates.beginDrag("space", "", sp.sid, "", "Space " + sp.sid);
                                }
                                if (dragging) GlobalStates.updateDrag(p.x, p.y);
                            }
                            onReleased: mouse => {
                                if (dragging) { dragging = false; GlobalStates.endDrag(); return; }
                                GlobalStates.overviewSelectedWorkspaceId = -1;
                                GlobalStates.focusSpace(sp.sid);
                            }
                            onCanceled: { if (dragging) { dragging = false; GlobalStates.cancelDrag(); } }
                        }

                        // × remove space (closes all its apps)
                        Rectangle {
                            visible: !GlobalStates.dragActive && GlobalStates.spaceIds.length > 1 && (sp.hovered || closeMa.containsMouse)
                            anchors { top: parent.top; right: parent.right; margins: 6 }
                            width: 24; height: 24; radius: 12
                            color: closeMa.containsMouse ? "#d9534f" : Appearance.colors.colLayer0
                            StyledText {
                                anchors.centerIn: parent
                                text: "×"
                                font.pixelSize: Appearance.font.pixelSize.normal
                                color: closeMa.containsMouse ? "#ffffff" : Appearance.colors.colOnLayer0
                            }
                            MouseArea {
                                id: closeMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: GlobalStates.removeSpace(sp.sid)
                            }
                        }
                    }
                }
            }

            // "+" new space (also a drop target for apps: move the app to a new space)
            Rectangle {
                id: plusTile
                readonly property bool isDropTarget: GlobalStates.dragActive && GlobalStates.dragTarget === GlobalStates.spaceIds.length + 1
                width: 72
                height: root.tileH
                radius: 16
                color: (plusMa.containsMouse || isDropTarget) ? Appearance.colors.colLayer2Hover : Appearance.colors.colLayer1
                border.width: isDropTarget ? 3 : 1
                border.color: isDropTarget ? Appearance.colors.colSecondary : Appearance.colors.colLayer2Border
                StyledText {
                    anchors.centerIn: parent
                    text: "+"
                    font.pixelSize: 30
                    color: Appearance.colors.colOnLayer1
                }
                MouseArea {
                    id: plusMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { GlobalStates.createSpace(); flick.contentX = Math.max(0, flick.contentWidth - flick.width + 100); }
                }
            }
        }
    }
}
