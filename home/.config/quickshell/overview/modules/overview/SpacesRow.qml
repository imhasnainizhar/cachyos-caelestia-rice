import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import "../../common"
import "../../common/functions"
import "../../common/widgets"
import "../../services"

// Spaces overview (Grok Bot 2026-12-08): row of spaces along the bottom.
// Scrolls sideways on overflow. Each space: number, app icons preview, "n apps",
// × (closes all its apps and removes the space). Hidden spaces (Ctrl+H) collapse.
// "+" at the end adds a space.
Item {
    id: root
    required property var panelWindow
    property real maxWidth: 1600
    readonly property int tileW: 210
    readonly property int hiddenW: 96
    readonly property int tileH: 132
    readonly property int gap: 12
    readonly property int pad: 14

    implicitHeight: tileH + pad * 2
    implicitWidth: Math.min(maxWidth, rowContent.implicitWidth + pad * 2)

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
        contentWidth: rowContent.implicitWidth
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.horizontal: ScrollBar { policy: flick.contentWidth > flick.width ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }
        // mouse wheel scrolls sideways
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
                model: GlobalStates.spaceIds
                delegate: Item {
                    id: sp
                    required property int modelData
                    readonly property int sid: modelData
                    readonly property bool hiddenSp: GlobalStates.isHidden(sid)
                    readonly property var wins: { HyprlandData.windowList; return GlobalStates.windowsOf(sid); }
                    readonly property bool isActive: GlobalStates.activeSpace === sid
                    readonly property bool isShown: GlobalStates.shownSpace === sid
                    property bool hovered: hover.hovered
                    width: root.tileW   // hidden spaces keep full size so their app icons fit
                    height: root.tileH
                    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    onHoveredChanged: GlobalStates.hoveredSpace = hovered ? sid : (GlobalStates.hoveredSpace === sid ? -1 : GlobalStates.hoveredSpace)
                    HoverHandler { id: hover }

                    Rectangle {
                        anchors.fill: parent
                        radius: 16
                        color: sp.hovered ? Appearance.colors.colLayer2Hover : Appearance.colors.colLayer2
                        border.width: sp.isShown ? 2 : 1
                        border.color: sp.isShown ? Appearance.colors.colPrimary : Appearance.colors.colLayer2Border
                        opacity: sp.hiddenSp ? 0.7 : 1

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { GlobalStates.overviewSelectedWorkspaceId = -1; GlobalStates.focusSpace(sp.sid); }
                        }

                        StyledText {
                            id: title
                            anchors { left: parent.left; top: parent.top; margins: 10 }
                            text: sp.hiddenSp ? String(sp.sid) : "Space " + sp.sid
                            font.pixelSize: Appearance.font.pixelSize.small
                            font.weight: sp.isActive ? Font.Bold : Font.Normal
                            color: sp.isActive ? Appearance.colors.colPrimary : Appearance.colors.colOnLayer2
                        }

                        // preview: app icons
                        Flow {
                            visible: !sp.hiddenSp
                            anchors { left: parent.left; right: parent.right; top: title.bottom; bottom: footer.top; margins: 10 }
                            spacing: 6
                            Repeater {
                                model: sp.wins.slice(0, 10)
                                delegate: Image {
                                    required property var modelData
                                    readonly property var entry: { DesktopEntries.applications.values; return DesktopEntries.heuristicLookup(modelData.w.class); }
                                    readonly property string iconName: `${entry?.icon ?? ""}`.replace(/^image:\/\/icon\//, "").split("?")[0].trim()
                                    source: iconName.length > 0 ? Quickshell.iconPath(iconName, "image-missing") : Quickshell.iconPath("application-x-executable", "image-missing")
                                    width: 30; height: 30
                                    sourceSize: Qt.size(30, 30)
                                    opacity: modelData.minimized ? 0.45 : 1
                                }
                            }
                        }

                        // Hidden space (Ctrl+H): its open apps shown as ICONS ONLY
                        // (no previews, no titles), centred, "+N" when too many,
                        // with a subtle eye-off "hidden" mark (Grok Bot 2026-12-08, t56u)
                        Grid {
                            id: hiddenIcons
                            visible: sp.hiddenSp && sp.wins.length > 0
                            anchors { left: parent.left; right: parent.right; top: title.bottom; bottom: hiddenMark.top; leftMargin: 10; rightMargin: 10; topMargin: 6; bottomMargin: 2 }
                            readonly property int maxSlots: 10
                            readonly property int shown: sp.wins.length > maxSlots ? maxSlots - 1 : sp.wins.length
                            readonly property int extra: sp.wins.length - shown
                            readonly property int cols: Math.max(1, Math.floor((width + columnSpacing) / (32 + columnSpacing)))
                            columns: Math.max(1, Math.min(cols, shown + (extra > 0 ? 1 : 0)))
                            spacing: 6
                            horizontalItemAlignment: Grid.AlignHCenter
                            verticalItemAlignment: Grid.AlignVCenter
                            transform: Translate {
                                x: Math.max(0, (hiddenIcons.width - hiddenIcons.implicitWidth) / 2)
                                y: Math.max(0, (hiddenIcons.height - hiddenIcons.implicitHeight) / 2)
                            }
                            Repeater {
                                model: sp.wins.slice(0, hiddenIcons.shown)
                                delegate: Image {
                                    required property var modelData
                                    readonly property var entry: { DesktopEntries.applications.values; return DesktopEntries.heuristicLookup(modelData.w.class); }
                                    readonly property string iconName: `${entry?.icon ?? ""}`.replace(/^image:\/\/icon\//, "").split("?")[0].trim()
                                    source: iconName.length > 0 ? Quickshell.iconPath(iconName, "image-missing") : Quickshell.iconPath("application-x-executable", "image-missing")
                                    width: 32; height: 32
                                    sourceSize: Qt.size(32, 32)
                                    opacity: modelData.minimized ? 0.4 : 0.8
                                }
                            }
                            Rectangle {
                                visible: hiddenIcons.extra > 0
                                width: 32; height: 32; radius: 16
                                color: Appearance.colors.colLayer0
                                StyledText {
                                    anchors.centerIn: parent
                                    text: "+" + hiddenIcons.extra
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    color: Appearance.colors.colOnLayer0
                                }
                            }
                        }
                        StyledText {
                            visible: sp.hiddenSp && sp.wins.length === 0
                            anchors.centerIn: parent
                            text: "No apps"
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: Appearance.colors.colOnLayer1Inactive
                        }

                        StyledText {
                            id: footer
                            anchors { left: parent.left; bottom: parent.bottom; margins: 10 }
                            visible: !sp.hiddenSp
                            text: GlobalStates.appsLabel(sp.wins.length)
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: Appearance.colors.colOnLayer1
                        }

                        // subtle hidden indicator: eye-off + "Hidden" at the bottom of hidden tiles
                        Row {
                            id: hiddenMark
                            visible: sp.hiddenSp
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 }
                            spacing: 4
                            opacity: 0.65
                            Text {
                                text: "visibility_off"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 14
                                color: Appearance.colors.colOnLayer1Inactive
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            StyledText {
                                text: "Hidden"
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                color: Appearance.colors.colOnLayer1Inactive
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        // × remove space (closes all its apps)
                        Rectangle {
                            visible: GlobalStates.spaceIds.length > 1 && (sp.hovered || closeMa.containsMouse)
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

            // "+" new space
            Rectangle {
                width: 72
                height: root.tileH
                radius: 16
                color: plusMa.containsMouse ? Appearance.colors.colLayer2Hover : Appearance.colors.colLayer1
                border.width: 1
                border.color: Appearance.colors.colLayer2Border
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
