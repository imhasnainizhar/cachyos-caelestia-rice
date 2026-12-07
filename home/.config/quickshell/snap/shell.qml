// Snap layout picker shown when hovering the green (maximize) title-bar button.
// Triggered from ~/.config/caelestia/hypr-windows.lua:
//   qs ipc -c snap call picker open <0xaddress> <x> <y> <accentHex>
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    property string addr: ""
    property int px: 0
    property int py: 0
    property color accent: "#ebbca8"
    property bool shown: false
    property var targetScreen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null

    // fractions of the usable screen: [x, y, w, h]
    readonly property var layouts: [
        [[0, 0, 0.5, 1], [0.5, 0, 0.5, 1]],
        [[0, 0, 1, 0.5], [0, 0.5, 1, 0.5]],
        [[0, 0, 0.5, 0.5], [0.5, 0, 0.5, 0.5], [0, 0.5, 0.5, 0.5], [0.5, 0.5, 0.5, 0.5]],
        [[0, 0, 1 / 3, 1], [1 / 3, 0, 1 / 3, 1], [2 / 3, 0, 1 / 3, 1]],
        [[0, 0, 2 / 3, 1], [2 / 3, 0, 1 / 3, 1]],
        [[0, 0, 1 / 3, 1], [1 / 3, 0, 2 / 3, 1]],
        [[0, 0, 0.5, 1], [0.5, 0, 0.5, 0.5], [0.5, 0.5, 0.5, 0.5]],
        [[0, 0, 1, 1]],
        [[0.2, 0.12, 0.6, 0.72]]
    ]

    function screenFor(x, y) {
        for (const s of Quickshell.screens) {
            if (x >= s.x && x < s.x + s.width && y >= s.y && y < s.y + s.height)
                return s;
        }
        return Quickshell.screens[0];
    }

    function snap(z) {
        Quickshell.execDetached(["hyprctl", "eval",
            `HF.snap("${root.addr}", ${z[0]}, ${z[1]}, ${z[2]}, ${z[3]})`]);
        root.shown = false;
    }

    IpcHandler {
        target: "picker"

        function open(addr: string, x: int, y: int, accent: string): void {
            root.addr = addr;
            root.px = x;
            root.py = y;
            if (accent.length === 6)
                root.accent = "#" + accent;
            root.targetScreen = root.screenFor(x, y);
            root.shown = true;
            hideTimer.interval = 1300;
            hideTimer.restart();
        }

        function hide(): void {
            root.shown = false;
        }
    }

    Timer {
        id: hideTimer
        interval: 1300
        onTriggered: root.shown = false
    }

    PanelWindow {
        id: win

        visible: root.shown
        screen: root.targetScreen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "snap-picker"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors.top: true
        anchors.left: true
        implicitWidth: panel.width
        implicitHeight: panel.height

        readonly property int sx: root.targetScreen ? root.targetScreen.x : 0
        readonly property int sy: root.targetScreen ? root.targetScreen.y : 0
        readonly property int sw: root.targetScreen ? root.targetScreen.width : 1920
        readonly property int sh: root.targetScreen ? root.targetScreen.height : 1080

        margins.left: Math.max(6, Math.min(root.px - sx - implicitWidth + 40, sw - implicitWidth - 6))
        margins.top: (root.py - sy + 6 + implicitHeight < sh) ? root.py - sy + 6 : Math.max(6, root.py - sy - 34 - implicitHeight)

        Rectangle {
            id: panel

            width: grid.width + 24
            height: grid.height + title.height + 30
            radius: 14
            color: "#ee1f1b19"
            border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.35)
            border.width: 1

            HoverHandler {
                onHoveredChanged: {
                    if (hovered) {
                        hideTimer.stop();
                    } else {
                        hideTimer.interval = 350;
                        hideTimer.restart();
                    }
                }
            }

            Text {
                id: title
                anchors.top: parent.top
                anchors.topMargin: 10
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Snap layout"
                color: "#d4c3bc"
                font.pixelSize: 11
                font.weight: Font.Medium
            }

            Grid {
                id: grid
                anchors.top: title.bottom
                anchors.topMargin: 8
                anchors.horizontalCenter: parent.horizontalCenter
                columns: 3
                spacing: 8

                Repeater {
                    model: root.layouts

                    Rectangle {
                        id: tile
                        required property var modelData
                        width: 92
                        height: 58
                        radius: 8
                        color: "#2d2927"
                        border.color: "#50443f"
                        border.width: 1

                        Repeater {
                            model: tile.modelData

                            Rectangle {
                                id: zone
                                required property var modelData
                                x: 4 + modelData[0] * (tile.width - 8) + 1.5
                                y: 4 + modelData[1] * (tile.height - 8) + 1.5
                                width: modelData[2] * (tile.width - 8) - 3
                                height: modelData[3] * (tile.height - 8) - 3
                                radius: 4
                                color: zoneMouse.containsMouse ? root.accent : "#50443f"
                                Behavior on color { ColorAnimation { duration: 90 } }

                                MouseArea {
                                    id: zoneMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.snap(zone.modelData)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
