pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.utils

Item {
    id: root

    required property PopoutState popouts

    property bool outOpen
    property bool inOpen

    implicitWidth: Tokens.sizes.bar.audioWidth + Tokens.padding.large * 2
    implicitHeight: layout.implicitHeight

    ColumnLayout {
        id: layout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.spacing.medium

        // ===== Output =====
        StyledText {
            text: Tr.trCtx("Output", "audio output")
            font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.medium

            IconButton {
                icon: SoundState.outputIcon
                isToggle: true
                checked: !Audio.muted
                type: IconButton.Tonal
                onClicked: {
                    const a = Audio.sink?.audio;
                    if (a)
                        a.muted = !a.muted;
                }
            }

            CustomMouseArea {
                Layout.fillWidth: true
                implicitHeight: Tokens.padding.medium * 3

                onWheel: event => {
                    if (event.angleDelta.y > 0)
                        Audio.incrementVolume();
                    else if (event.angleDelta.y < 0)
                        Audio.decrementVolume();
                }

                StyledSlider {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    implicitHeight: parent.implicitHeight

                    enabled: !Audio.muted
                    value: Audio.volume
                    onInteraction: value => Audio.setVolume(value)
                }
            }

            StyledText {
                Layout.preferredWidth: 38
                horizontalAlignment: Text.AlignRight
                text: Audio.muted ? Tr.tr("Muted") : Math.round(Audio.volume * 100) + "%"
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.body.small
            }
        }

        DeviceRow {
            header: true
            node: Audio.sink
            icon: SoundState.iconFor(Audio.sink)
            expanded: root.outOpen
            onClicked: root.outOpen = !root.outOpen
        }

        Repeater {
            model: root.outOpen ? Audio.sinks : []

            DeviceRow {
                required property PwNode modelData

                node: modelData
                icon: SoundState.iconFor(modelData)
                active: Audio.sink?.id === modelData.id
                onClicked: Audio.setAudioSink(modelData)
            }
        }

        // ===== Input =====
        StyledText {
            Layout.topMargin: Tokens.spacing.medium
            text: Tr.trCtx("Input", "audio input")
            font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.medium

            IconButton {
                icon: Icons.getMicVolumeIcon(Audio.sourceVolume, Audio.sourceMuted)
                isToggle: true
                checked: !Audio.sourceMuted
                type: IconButton.Tonal
                onClicked: {
                    const a = Audio.source?.audio;
                    if (a)
                        a.muted = !a.muted;
                }
            }

            CustomMouseArea {
                Layout.fillWidth: true
                implicitHeight: Tokens.padding.medium * 3

                onWheel: event => {
                    if (event.angleDelta.y > 0)
                        Audio.incrementSourceVolume();
                    else if (event.angleDelta.y < 0)
                        Audio.decrementSourceVolume();
                }

                StyledSlider {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    implicitHeight: parent.implicitHeight

                    enabled: !Audio.sourceMuted
                    value: Audio.sourceVolume
                    onInteraction: value => Audio.setSourceVolume(value)
                }
            }

            StyledText {
                Layout.preferredWidth: 38
                horizontalAlignment: Text.AlignRight
                text: Audio.sourceMuted ? Tr.tr("Muted") : Math.round(Audio.sourceVolume * 100) + "%"
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.body.small
            }
        }

        // Live mic level meter
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.medium

            MaterialIcon {
                text: "graphic_eq"
                color: Colours.palette.m3onSurfaceVariant
                fontStyle: Tokens.font.icon.small
            }

            StyledProgressBar {
                Layout.fillWidth: true
                implicitHeight: 6
                value: Audio.sourceMuted ? 0 : Math.min(1, micPeak.peak)
                opacity: Audio.sourceMuted ? 0.4 : 1

                PwNodePeakMonitor {
                    id: micPeak

                    node: Audio.source
                    enabled: root.popouts.currentName === "sound" && root.popouts.hasCurrent && !!Audio.source
                }

                Behavior on value {
                    NumberAnimation {
                        duration: 60
                    }
                }
            }
        }

        DeviceRow {
            header: true
            node: Audio.source
            icon: SoundState.sourceIconFor(Audio.source)
            expanded: root.inOpen
            onClicked: root.inOpen = !root.inOpen
        }

        Repeater {
            model: root.inOpen ? Audio.sources : []

            DeviceRow {
                required property PwNode modelData

                node: modelData
                icon: SoundState.sourceIconFor(modelData)
                active: Audio.source?.id === modelData.id
                onClicked: Audio.setAudioSource(modelData)
            }
        }

        IconTextButton {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.medium
            inactiveColour: Colours.palette.m3primaryContainer
            inactiveOnColour: Colours.palette.m3onPrimaryContainer
            verticalPadding: Tokens.padding.extraSmall
            text: Tr.tr("Open settings")
            icon: "settings"

            onClicked: root.popouts.detachRequested("audio")
        }
    }

    component DeviceRow: StyledRect {
        id: row

        property var node
        property string icon
        property bool header
        property bool expanded
        property bool active
        signal clicked

        Layout.fillWidth: true
        implicitHeight: rowLayout.implicitHeight + Tokens.padding.small * 2
        radius: Tokens.rounding.small
        color: header ? Colours.palette.m3surfaceContainerHigh : active ? Colours.palette.m3secondaryContainer : "transparent"

        StateLayer {
            radius: row.radius
            color: row.active ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurface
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
                fill: row.active ? 1 : 0
                color: row.active ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
            }

            StyledText {
                Layout.fillWidth: true
                text: row.node ? (row.node.description || row.node.nickname || row.node.name) : Tr.tr("No device")
                elide: Text.ElideRight
                color: row.active ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurface
                font: Tokens.font.body.small
            }

            MaterialIcon {
                visible: row.active || row.header
                text: row.header ? (row.expanded ? "expand_less" : "expand_more") : "check"
                color: Colours.palette.m3onSecondaryContainer
            }
        }
    }
}
