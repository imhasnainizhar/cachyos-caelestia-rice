pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell.Wayland
import Caelestia.Config
import qs.components
import qs.components.images
import qs.services

WlSessionLockSurface {
    id: root

    required property WlSessionLock lock
    required property Pam pam
    property bool instant: false

    readonly property alias unlocking: unlockAnim.running
    readonly property real targetWidth: (root.screen?.height ?? 1080) * lockContent.Tokens.sizes.lock.heightMult * lockContent.Tokens.sizes.lock.ratio
    readonly property real targetHeight: (root.screen?.height ?? 1080) * lockContent.Tokens.sizes.lock.heightMult

    contentItem.Config.screen: screen?.name ?? ""
    contentItem.Tokens.screen: screen?.name ?? ""

    color: "transparent"

    Connections {
        function onUnlock(): void {
            if (!unlockAnim.running)
                unlockAnim.start();
        }

        target: root.lock
    }

    SequentialAnimation {
        id: unlockAnim

        ParallelAnimation {
            Anim {
                target: lockContent
                properties: "implicitWidth,implicitHeight"
                to: lockContent.size
            }
            Anim {
                target: lockBg
                property: "radius"
                to: lockContent.radius
            }
            Anim {
                target: content
                property: "scale"
                to: 0
            }
            Anim {
                target: content
                property: "opacity"
                to: 0
                type: Anim.StandardSmall
            }
            Anim {
                target: lockIcon
                property: "opacity"
                to: 1
                type: Anim.StandardLarge
            }
            Anim {
                target: background
                property: "opacity"
                to: 0
                type: Anim.StandardLarge
            }
            SequentialAnimation {
                PauseAnimation {
                    duration: Tokens.anim.durations.small
                }
                Anim {
                    type: Anim.Standard
                    target: lockContent
                    property: "opacity"
                    to: 0
                }
            }
        }
        PropertyAction {
            target: root.lock
            property: "locked"
            value: false
        }
    }

    ParallelAnimation {
        id: initAnim

        running: !root.instant

        // 1) Fade in the blurred background over open apps, then cross-fade open apps -> wallpaper behind the blur
        SequentialAnimation {
            Anim {
                target: background
                property: "opacity"
                to: 1
                type: Anim.StandardLarge
            }
            Anim {
                target: wallpaperLayer
                property: "opacity"
                to: 1
                duration: Tokens.anim.durations.large
                easing: Tokens.anim.standard
            }
        }

        // 2) Lock card intro animation
        SequentialAnimation {
            ParallelAnimation {
                Anim {
                    target: lockContent
                    property: "scale"
                    to: 1
                    type: Anim.FastSpatial
                }
                Anim {
                    target: lockContent
                    property: "rotation"
                    to: 360
                    duration: Tokens.anim.durations.expressiveFastSpatial
                    easing: Tokens.anim.standardAccel
                }
            }
            ParallelAnimation {
                Anim {
                    target: lockIcon
                    property: "rotation"
                    to: 360
                    easing: Tokens.anim.standardDecel
                }
                Anim {
                    type: Anim.DefaultEffects
                    target: lockIcon
                    property: "opacity"
                    to: 0
                }
                Anim {
                    type: Anim.DefaultEffects
                    target: content
                    property: "opacity"
                    to: 1
                }
                Anim {
                    target: content
                    property: "scale"
                    to: 1
                }
                Anim {
                    target: lockBg
                    property: "radius"
                    to: lockContent.Tokens.rounding.extraLarge * 1.5
                }
                Anim {
                    target: lockContent
                    property: "implicitWidth"
                    to: root.targetWidth
                }
                Anim {
                    target: lockContent
                    property: "implicitHeight"
                    to: root.targetHeight
                }
            }
        }
    }

    Item {
        id: background

        anchors.fill: parent
        opacity: root.instant ? 1 : 0

        layer.enabled: true
        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1
            blurMax: 64
            blurMultiplier: 1
        }

        // Solid fallback so open apps can never bleed through on instant lock before wallpaper finishes decoding
        Rectangle {
            anchors.fill: parent
            color: Colours.palette.m3surface
            visible: root.instant
        }

        // Live desktop capture used only during the initial normal-lock cross-fade; unloaded once wallpaper is opaque
        Loader {
            id: screencopyLoader

            anchors.fill: parent
            active: !root.instant && root.screen !== null && wallpaperLayer.opacity < 1
            sourceComponent: screencopyBackground
        }

        // Current wallpaper cross-fades in over the live desktop behind the blurred lock background
        CachingImage {
            id: wallpaperLayer

            anchors.fill: parent
            path: Wallpapers.current
            fillMode: Image.PreserveAspectCrop
            opacity: root.instant ? 1 : 0
        }
    }

    Component {
        id: screencopyBackground

        ScreencopyView {
            captureSource: root.screen
        }
    }

    Item {
        id: lockContent

        readonly property int size: lockIcon.implicitHeight + Tokens.padding.large * 4
        readonly property int radius: size / 4 * Tokens.rounding.scale

        anchors.centerIn: parent
        implicitWidth: root.instant ? root.targetWidth : size
        implicitHeight: root.instant ? root.targetHeight : size

        visible: Config.lock.enabled
        rotation: root.instant ? 360 : 180
        scale: root.instant ? 1 : 0

        StyledRect {
            id: lockBg

            anchors.fill: parent
            color: Colours.palette.m3surface
            radius: root.instant ? lockContent.Tokens.rounding.extraLarge * 1.5 : parent.radius
            opacity: Colours.transparency.enabled ? Colours.transparency.base : 1

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                blurMax: 15
                shadowColor: Qt.alpha(Colours.palette.m3shadow, 0.7)
            }
        }

        MaterialIcon {
            id: lockIcon

            anchors.centerIn: parent
            text: "lock"
            fontStyle: Tokens.font.icon.builders.extraLarge.scale(4).weight(Font.Bold).build()
            rotation: root.instant ? 360 : 180
            opacity: root.instant ? 0 : 1
        }

        Content {
            id: content

            anchors.centerIn: parent
            width: root.targetWidth - Tokens.padding.extraLargeIncreased
            height: root.targetHeight - Tokens.padding.extraLargeIncreased

            lock: root
            opacity: root.instant ? 1 : 0
            scale: root.instant ? 1 : 0
        }
    }
}
