import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.misc
import qs.services

// Bar status icon for screenshots / screen recording (added 2026-12-08).
// Sits directly below the headphone ("sound") icon. Hovering opens the CapturePopout.
// While recording it turns red and pulses.
Item {
    id: root

    readonly property bool recording: Recorder.running
    property color colour: Colours.palette.m3secondary

    implicitWidth: icon.implicitWidth
    implicitHeight: icon.implicitHeight

    Ref {
        service: Recorder
    }

    MaterialIcon {
        id: icon

        anchors.centerIn: parent
        animate: true
        text: "screenshot_monitor"
        color: root.recording ? Colours.palette.m3error : root.colour
        fontStyle: Tokens.font.icon.medium
        fill: 1

        SequentialAnimation on opacity {
            running: root.recording
            loops: Animation.Infinite
            alwaysRunToEnd: true
            Anim { from: 1; to: 0.3; duration: 700 }
            Anim { from: 0.3; to: 1; duration: 700 }
        }
    }

    // small red dot indicator
    Rectangle {
        visible: root.recording
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: -2
        anchors.topMargin: -1
        width: 7
        height: 7
        radius: 3.5
        color: Colours.palette.m3error
    }
}
