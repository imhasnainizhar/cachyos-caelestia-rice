import "media"
import QtQuick
import QtQuick.Layouts
import M3Shapes
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services

Item {
    id: root

    required property ScreenState screenState

    implicitWidth: Tokens.sizes.dashboard.mediaTabWidth
    implicitHeight: Tokens.sizes.dashboard.mediaTabHeight

    BackgroundShapes {
        anchors.fill: parent
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.extraLarge

        CoverVisualiser {
            Layout.fillHeight: true
            implicitWidth: Tokens.sizes.dashboard.mediaSectionWidth
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            state: Players.active ? "" : "noMedia"

            states: State {
                name: "noMedia"

                PropertyChanges {
                    noMedia.opacity: 1
                    content.opacity: 0
                }
            }

            transitions: [
                Transition {
                    from: ""

                    SequentialAnimation {
                        Anim {
                            target: content
                            property: "opacity"
                            type: Anim.DefaultEffects
                        }
                        Anim {
                            target: noMedia
                            property: "opacity"
                            type: Anim.SlowEffects
                        }
                    }
                },
                Transition {
                    to: ""

                    SequentialAnimation {
                        Anim {
                            target: noMedia
                            property: "opacity"
                            type: Anim.DefaultEffects
                        }
                        Anim {
                            target: content
                            property: "opacity"
                            type: Anim.SlowEffects
                        }
                    }
                }
            ]

            Loader {
                id: noMedia

                anchors.centerIn: parent
                anchors.horizontalCenterOffset: -Tokens.padding.extraLarge * 2
                asynchronous: true
                active: opacity > 0
                opacity: 0

                sourceComponent: ColumnLayout {
                    spacing: Tokens.spacing.small

                    MaterialShape {
                        Layout.topMargin: (pathBounds().height - implicitSize) / 2
                        Layout.bottomMargin: (pathBounds().height - implicitSize) / 2 + Tokens.spacing.small
                        Layout.alignment: Qt.AlignHCenter
                        color: Colours.palette.m3primaryContainer
                        implicitSize: icon.implicitHeight + Tokens.padding.extraLarge * 2
                        shape: MaterialShape.ClamShell

                        Behavior on color {
                            CAnim {}
                        }

                        MaterialIcon {
                            id: icon

                            anchors.centerIn: parent
                            text: "queue_music"
                            fontStyle: Tokens.font.icon.builders.large.scale(2).build()
                            color: Colours.palette.m3onPrimaryContainer
                        }
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Tr.tr("Nothing playing")
                        font: Tokens.font.headline.medium
                    }

                    StyledText {
                        text: Tr.tr("Play something for it to show up here!")
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.large
                    }
                }
            }

            Loader {
                id: content

                anchors.fill: parent
                asynchronous: true
                active: opacity > 0

                sourceComponent: RowLayout {
                    // Spacing is carried by the lyrics column's left margin so it can animate away with the column
                    spacing: 0

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: Tokens.spacing.largeIncreased

                        Details {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                        }

                        // Player picker moves here when the lyrics column (which normally holds it) is hidden
                        // Grows in (height + fade) when the lyrics column collapses, shrinks away when it returns
                        PlayerSelector {
                            id: movedSelector

                            readonly property bool shown: !lyricsColumn.showLyrics
                            readonly property real fullHeight: implicitHeight

                            Layout.alignment: Qt.AlignRight
                            Layout.preferredWidth: Tokens.sizes.dashboard.mediaSectionWidth
                            availableWidth: Tokens.sizes.dashboard.mediaSectionWidth

                            Layout.preferredHeight: shown ? fullHeight : 0
                            Layout.maximumHeight: Layout.preferredHeight
                            Layout.minimumHeight: 0
                            clip: true
                            opacity: shown ? 1 : 0
                            enabled: shown

                            Behavior on Layout.preferredHeight {
                                Anim {}
                            }

                            Behavior on opacity {
                                Anim {
                                    type: movedSelector.shown ? Anim.SlowEffects : Anim.DefaultEffects
                                }
                            }
                        }
                    }

                    LyricsAndSelector {
                        id: lyricsColumn

                        readonly property real sectionWidth: Tokens.sizes.dashboard.mediaSectionWidth
                        Layout.fillHeight: true
                        Layout.minimumWidth: 0
                        Layout.leftMargin: showLyrics ? Tokens.spacing.extraLarge : 0
                        Layout.preferredWidth: showLyrics ? sectionWidth : 0
                        implicitWidth: sectionWidth

                        Behavior on Layout.preferredWidth {
                            Anim {}
                        }

                        Behavior on Layout.leftMargin {
                            Anim {}
                        }
                    }
                }
            }
        }
    }
}
