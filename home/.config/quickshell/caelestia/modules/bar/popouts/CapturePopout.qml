pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.components.misc
import qs.services

// Popout for the bar "capture" status icon (added 2026-12-08): screenshots and screen recording.
Item {
    id: root

    required property PopoutState popouts
    readonly property string home: Quickshell.env("HOME")
    readonly property string helper: root.home + "/.local/bin/caelestia-capture"

    function run(action: string): void {
        root.popouts.hasCurrent = false;
        // immediately collapse bar + popout before grim/slurp/recorder so sidebar is never captured
        Quickshell.execDetached(["qs", "-c", "caelestia", "ipc", "call", "capturebar", "hide", "1500"]);
        Qt.callLater(() => Quickshell.execDetached(["bash", "-c", `sleep 0.25; exec "${root.helper}" ${action}`]));
    }

    implicitWidth: Tokens.sizes.bar.audioWidth + Tokens.padding.large * 2
    implicitHeight: layout.implicitHeight

    Ref {
        service: Recorder
    }

    ColumnLayout {
        id: layout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.spacing.extraSmall

        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: Tokens.spacing.extraSmall
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: "screenshot_monitor"
                color: Colours.palette.m3primary
                fontStyle: Tokens.font.icon.small
            }
            StyledText {
                Layout.fillWidth: true
                text: "Capture"
                font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
            }
            StyledRect {
                visible: Recorder.running
                radius: Tokens.rounding.full
                color: Colours.palette.m3error
                implicitWidth: recLabel.implicitWidth + Tokens.padding.medium * 2
                implicitHeight: recLabel.implicitHeight + Tokens.padding.small * 2

                StyledText {
                    id: recLabel
                    anchors.centerIn: parent
                    text: "● REC"
                    color: Colours.palette.m3onError
                    font: Tokens.font.mono.small
                }

                SequentialAnimation on opacity {
                    running: Recorder.running
                    loops: Animation.Infinite
                    Anim { from: 1; to: 0.35; duration: 600 }
                    Anim { from: 0.35; to: 1; duration: 600 }
                }
            }
        }

        MenuRow {
            icon: "screenshot_monitor"
            text: "Screenshot full screen"
            onClicked: root.run("screenshot")
        }
        MenuRow {
            icon: "crop"
            text: "Screenshot region"
            onClicked: root.run("screenshot-region")
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.extraSmall
            Layout.bottomMargin: Tokens.spacing.extraSmall
            implicitHeight: 1
            color: Colours.palette.m3outlineVariant
        }

        MenuRow {
            icon: "screen_record"
            text: "Record full screen"
            disabled: Recorder.running
            onClicked: root.run("record")
        }
        MenuRow {
            icon: "crop"
            text: "Record region"
            disabled: Recorder.running
            onClicked: root.run("record-region")
        }
        MenuRow {
            icon: "volume_up"
            text: "Record with audio"
            sub: "full screen + system sound"
            disabled: Recorder.running
            onClicked: root.run("record-audio")
        }

        MenuRow {
            visible: Recorder.running
            icon: "stop_circle"
            text: "Stop recording"
            danger: true
            onClicked: root.run("stop")
        }
    }

    component MenuRow: StyledRect {
        id: row

        property string icon
        property string text
        property string sub: ""
        property bool danger: false
        property bool disabled: false
        signal clicked

        Layout.fillWidth: true
        implicitHeight: rowLayout.implicitHeight + Tokens.padding.small * 2
        radius: Tokens.rounding.full
        opacity: row.disabled ? 0.4 : 1
        color: row.danger ? Colours.palette.m3errorContainer : "transparent"

        StateLayer {
            radius: row.radius
            disabled: row.disabled
            color: row.danger ? Colours.palette.m3onErrorContainer : Colours.palette.m3onSurface
            onClicked: row.clicked()
        }

        RowLayout {
            id: rowLayout

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: Tokens.padding.medium
            anchors.rightMargin: Tokens.padding.medium
            spacing: Tokens.spacing.medium

            MaterialIcon {
                text: row.icon
                color: row.danger ? Colours.palette.m3onErrorContainer : Colours.palette.m3onSurfaceVariant
                fontStyle: Tokens.font.icon.medium
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: row.text
                    color: row.danger ? Colours.palette.m3onErrorContainer : Colours.palette.m3onSurface
                    font: Tokens.font.body.small
                    elide: Text.ElideRight
                }
                StyledText {
                    visible: row.sub.length > 0
                    Layout.fillWidth: true
                    text: row.sub
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.body.small
                    elide: Text.ElideRight
                }
            }
        }

    }
}
