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

// Spaces overview (Grok Bot 2026-12-08): floating apps box at the top centre.
// Shows the apps of the selected/current space only; tiles are centred and the
// box scrolls vertically when there are too many. Hidden spaces show nothing.
//  - click an app: focus it and close the overview
//  - apps minimized from this space are dimmed; clicking one restores it
Item {
    id: root
    required property var panelWindow
    readonly property int space: GlobalStates.shownSpace
    // Ctrl+H (2026-12-14): previews hidden -> tiles show the app icon only
    readonly property bool hiddenSpace: false
    readonly property bool iconsOnly: GlobalStates.previewsHidden
    readonly property var entries: { HyprlandData.windowList; return GlobalStates.windowsOf(space); }
    readonly property int count: { HyprlandData.windowList; return GlobalStates.windowsOf(space).length; }

    readonly property int tileW: 232
    readonly property int tileH: 150
    readonly property int gap: 14
    readonly property int pad: 18
    property real maxHeight: 600

    function toplevelFor(address) {
        const vals = ToplevelManager.toplevels.values;
        for (let i = 0; i < vals.length; i++) {
            if (`0x${vals[i].HyprlandToplevel?.address ?? ""}` === address) return vals[i];
        }
        return null;
    }

    implicitHeight: Math.min(maxHeight, header.implicitHeight + 10 + body.contentH + pad * 2)

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: Appearance.rounding.screenRounding * 0.2 + 12
        color: ColorUtils.applyAlpha(Appearance.colors.colLayer0, 0.92)
        border.width: 1
        border.color: Appearance.colors.colLayer0Border
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }   // clicks inside the box don't close the overview

        StyledText {
            id: header
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: root.pad }
            horizontalAlignment: Text.AlignHCenter
            text: "Space " + root.space + "  ·  " + GlobalStates.appsLabel(root.count) + (root.iconsOnly ? "  ·  previews hidden (Ctrl+H)" : "") + "  ·  drag an app onto a space below to move it" 
            color: Appearance.colors.colOnLayer1
            font.pixelSize: Appearance.font.pixelSize.small
        }

        Flickable {
            id: body
            readonly property real contentH: root.hiddenSpace || root.entries.length === 0 ? 70 : flow.implicitHeight
            anchors { left: parent.left; right: parent.right; top: header.bottom; bottom: parent.bottom; leftMargin: root.pad; rightMargin: root.pad; topMargin: 10; bottomMargin: root.pad }
            clip: true
            contentWidth: width
            contentHeight: contentH
            flickableDirection: Flickable.VerticalFlick
            interactive: !GlobalStates.dragActive
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: body.contentHeight > body.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }

            StyledText {
                visible: root.hiddenSpace || root.entries.length === 0
                width: body.width
                height: 70
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                text: root.hiddenSpace ? "This space is hidden  ·  Ctrl+H to show it" : "No apps in this space"
                color: Appearance.colors.colOnLayer1Inactive
            }

            Flow {
                id: flow
                width: body.width
                spacing: root.gap
                readonly property int perRow: Math.max(1, Math.floor((width + root.gap) / (root.tileW + root.gap)))
                readonly property real rowsWidth: Math.min(root.entries.length, perRow) * (root.tileW + root.gap) - root.gap
                leftPadding: Math.max(0, (width - rowsWidth) / 2)

                Repeater {
                    model: ScriptModel { values: root.entries; objectProp: "address" }
                    delegate: Item {
                        id: tile
                        required property var modelData
                        readonly property var win: modelData.w
                        readonly property bool minimized: modelData.minimized
                        readonly property var tl: { ToplevelManager.toplevels.values; return minimized ? null : root.toplevelFor(win.address); }
                        readonly property var entry: { DesktopEntries.applications.values; return DesktopEntries.heuristicLookup(win.class); }
                        readonly property string iconName: `${entry?.icon ?? ""}`.replace(/^image:\/\/icon\//, "").split("?")[0].trim()
                        readonly property string iconPath: iconName.length > 0 ? Quickshell.iconPath(iconName, "image-missing") : Quickshell.iconPath("application-x-executable", "image-missing")
                        property bool hovered: false
                        width: root.tileW
                        height: root.tileH
                        opacity: (GlobalStates.dragActive && GlobalStates.dragAddress === win.address) ? 0.35 : (minimized ? 0.45 : 1)

                        Rectangle {
                            id: card
                            anchors.fill: parent
                            radius: 14
                            color: tile.hovered ? Appearance.colors.colLayer2Hover : Appearance.colors.colLayer2
                            border.width: tile.hovered ? 2 : 1
                            border.color: tile.hovered ? Appearance.colors.colSecondary
                                : (tile.win.focusHistoryID === 0 && !tile.minimized ? Appearance.colors.colPrimary : Appearance.colors.colLayer2Border)

                            ScreencopyView {
                                id: preview
                                visible: tile.tl !== null && !root.iconsOnly
                                anchors { top: parent.top; left: parent.left; right: parent.right; bottom: label.top; margins: 8 }
                                captureSource: tile.tl
                                live: true
                                layer.enabled: true
                                layer.smooth: true
                                layer.effect: EffectsSupport.effectsAvailable ? previewMaskComp : null
                            }
                            Component { id: previewMaskComp; RoundedMask { mask: previewMask } }
                            Item {
                                id: previewMask
                                width: preview.width
                                height: preview.height
                                visible: false
                                layer.enabled: true
                                layer.smooth: true
                                Rectangle { anchors.fill: parent; radius: 8 }
                            }
                            Image {
                                visible: tile.tl === null || root.iconsOnly
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.verticalCenterOffset: -12
                                source: tile.iconPath
                                width: 56; height: 56
                                sourceSize: Qt.size(56, 56)
                            }
                            Rectangle {
                                visible: tile.minimized
                                anchors { top: parent.top; right: parent.right; margins: 8 }
                                radius: 8
                                height: 20
                                width: minText.implicitWidth + 14
                                color: Appearance.colors.colLayer0
                                StyledText {
                                    id: minText
                                    anchors.centerIn: parent
                                    text: "Minimized"
                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                    color: Appearance.colors.colOnLayer0
                                }
                            }
                            RowLayout {
                                id: label
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 }
                                height: 26
                                spacing: 6
                                Image {
                                    source: tile.iconPath
                                    Layout.preferredWidth: 18
                                    Layout.preferredHeight: 18
                                    sourceSize: Qt.size(18, 18)
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    text: tile.win.title || tile.win.class
                                    elide: Text.ElideRight
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    color: Appearance.colors.colOnLayer2
                                }
                            }
                            // click = focus/restore the app; drag onto a space slate = move it there
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                preventStealing: true
                                cursorShape: GlobalStates.dragActive ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                property point start
                                property bool dragging: false
                                onEntered: tile.hovered = true
                                onExited: tile.hovered = false
                                onPressed: mouse => { start = Qt.point(mouse.x, mouse.y); dragging = false; }
                                onPositionChanged: mouse => {
                                    if (!pressed) return;
                                    const p = mapToItem(null, mouse.x, mouse.y);
                                    if (!dragging && Math.hypot(mouse.x - start.x, mouse.y - start.y) > 10) {
                                        dragging = true;
                                        GlobalStates.beginDrag("window", tile.win.address, root.space, tile.iconPath, tile.win.title || tile.win.class);
                                    }
                                    if (dragging) GlobalStates.updateDrag(p.x, p.y);
                                }
                                onReleased: mouse => {
                                    if (dragging) { dragging = false; GlobalStates.endDrag(); return; }
                                    GlobalStates.activateWindow(tile.win.address, tile.minimized);
                                }
                                onCanceled: { if (dragging) { dragging = false; GlobalStates.cancelDrag(); } }
                            }
                        }
                    }
                }
            }
        }
    }
}
