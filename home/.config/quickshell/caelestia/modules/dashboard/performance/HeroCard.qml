pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import M3Shapes
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.utils

StyledRect {
    id: root

    required property string icon
    required property string label
    required property string subLabel
    required property color accent
    required property real usage
    required property real temperature

    property var selectorItems: []
    property int selectedIndex: 0
    readonly property bool hasSelector: selectorItems && selectorItems.length > 1

    signal selectorChosen(index: int)

    color: Colours.tPalette.m3surfaceContainer
    radius: Tokens.rounding.extraLarge

    implicitWidth: Tokens.sizes.dashboard.perfHeroCardWidth
    implicitHeight: Math.max(tempProg.implicitHeight + detailsRow.implicitHeight + Tokens.spacing.large, usageShape.implicitHeight + usageLabel.implicitHeight) + Tokens.padding.large * 2

    CircularProgress {
        id: tempProg

        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: Tokens.padding.large

        fgColour: root.accent

        spacing: Tokens.spacing.extraSmall
        strokeWidth: Tokens.padding.extraSmall
        implicitSize: Math.max(icon.implicitWidth, icon.implicitHeight) + Tokens.padding.medium * 2
        value: root.usage

        Behavior on clampedVal {
            Anim {}
        }

        MaterialIcon {
            id: icon

            anchors.centerIn: parent
            text: root.icon
            color: root.accent
            fontStyle: Tokens.font.icon.medium
        }
    }

    ColumnLayout {
        anchors.left: tempProg.right
        anchors.right: usageShape.left
        anchors.verticalCenter: tempProg.verticalCenter
        anchors.margins: Tokens.spacing.large
        spacing: Tokens.spacing.extraSmall

        StyledText {
            text: root.label
            font: Tokens.font.title.medium
            color: root.accent
        }

        StyledText {
            visible: !root.hasSelector
            Layout.fillWidth: true
            text: root.subLabel
            font: Tokens.font.body.small
            color: Colours.palette.m3onSurfaceVariant
            elide: Text.ElideRight
        }

        StyledRect {
            id: selectorBtn

            visible: root.hasSelector
            Layout.maximumWidth: parent.width
            implicitWidth: Math.min(parent.width, selectorRow.implicitWidth + Tokens.padding.small * 2)
            implicitHeight: selectorRow.implicitHeight + Tokens.padding.extraSmall * 2
            radius: implicitHeight / 2 * Math.min(1, Tokens.rounding.scale)
            color: Colours.palette.m3secondaryContainer

            StateLayer {
                color: Colours.palette.m3onSecondaryContainer
                onClicked: selectorMenu.expanded = !selectorMenu.expanded
            }

            RowLayout {
                id: selectorRow

                anchors.fill: parent
                anchors.leftMargin: Tokens.padding.small
                anchors.rightMargin: Tokens.padding.extraSmall
                spacing: Tokens.spacing.extraSmall

                StyledText {
                    Layout.fillWidth: true
                    text: root.subLabel
                    font: Tokens.font.body.small
                    color: Colours.palette.m3onSecondaryContainer
                    elide: Text.ElideRight
                }

                MaterialIcon {
                    text: "expand_more"
                    color: Colours.palette.m3onSecondaryContainer
                    fontStyle: Tokens.font.icon.small
                    rotation: selectorMenu.expanded ? 180 : 0

                    Behavior on rotation {
                        Anim {}
                    }
                }
            }

            Menu {
                id: selectorMenu

                attachTo: selectorBtn
                attachSideX: Menu.Left
                thisSideX: Menu.Left
                attachSideY: Menu.Bottom
                thisSideY: Menu.Top
                marginY: Tokens.spacing.extraSmall
                items: selectorVariants.instances
                active: items[root.selectedIndex] ?? items[0] ?? null
                onItemSelected: item => {
                    const chosen = item as SelectorMenuItem;
                    if (chosen && chosen.itemIndex >= 0)
                        root.selectorChosen(chosen.itemIndex);
                }

                Variants {
                    id: selectorVariants

                    model: root.hasSelector ? root.selectorItems : []

                    SelectorMenuItem {}
                }
            }
        }
    }

    ColumnLayout {
        id: detailsRow

        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: Tokens.padding.largeIncreased
        spacing: Tokens.spacing.extraSmall

        RowLayout {
            Layout.leftMargin: -Tokens.padding.extraSmall
            spacing: Tokens.spacing.extraSmall

            MaterialIcon {
                Layout.topMargin: Math.round(fontInfo.pointSize * 0.08)
                text: root.temperature > 90 ? "thermometer_alert" : "thermometer"
                color: root.temperature > 90 ? Colours.palette.m3error : root.accent
                fontStyle: Tokens.font.icon.medium
                fill: 1
            }

            StyledText {
                text: Units.formatSensorTemp(root.temperature)
                font: Tokens.font.body.builders.medium.build()
            }
        }

        StyledProgressBar {
            value: root.temperature / 100
            implicitHeight: Tokens.padding.small
            fgColour: root.accent
            indeterminate: isNaN(root.usage) || isNaN(root.temperature)
        }
    }

    MaterialShape {
        id: usageShape

        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Tokens.padding.medium

        implicitSize: Tokens.sizes.dashboard.perfUsageShapeSize
        color: Colours.palette.m3secondaryContainer
        shape: {
            if (root.usage >= 0.8)
                return MaterialShape.SoftBurst;
            if (root.usage >= 0.4)
                return MaterialShape.Sunny;
            return MaterialShape.Cookie4Sided;
        }

        Behavior on color {
            CAnim {}
        }

        StyledText {
            id: usageLabel

            anchors.bottom: parent.top
            anchors.horizontalCenter: parent.horizontalCenter

            // TRANSLATORS: labels the CPU or GPU utilisation percentage shown below it
            text: Tr.trCtx("Usage", "resource usage")
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.body.small
        }

        StyledText {
            anchors.centerIn: parent
            text: isNaN(root.usage) ? "..." : Strings.percentOne(root.usage)
            color: root.accent
            font: Tokens.font.headline.builders.small.width(50).build()
        }
    }

    component SelectorMenuItem: MenuItem {
        required property var modelData
        readonly property int itemIndex: {
            if (!root.selectorItems || !modelData)
                return -1;
            for (let i = 0; i < root.selectorItems.length; i++) {
                if (root.selectorItems[i]?.id === modelData.id)
                    return i;
            }
            return -1;
        }

        icon: itemIndex === root.selectedIndex ? "check" : ""
        text: modelData?.name ?? ""
        activeIcon: root.icon
    }
}
