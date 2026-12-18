import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    // Shown when lyrics exist. While a lookup is running the previous state is kept,
    // so the column doesn't pop open and closed again between "loading" and "not found".
    property bool showLyrics: Lyrics.hasLyrics

    function updateShown(): void {
        if (Lyrics.hasLyrics)
            root.showLyrics = true;
        else if (!Lyrics.loading)
            root.showLyrics = false;
    }

    Connections {
        target: Lyrics

        function onLyricsChanged(): void {
            root.updateShown();
        }

        function onLoadingChanged(): void {
            root.updateShown();
        }
    }

    Component.onCompleted: updateShown()


    // Collapse smoothly: the layout animates this column's width (see Media.qml),
    // while its content keeps its natural width and fades out, clipped by this item.
    opacity: showLyrics ? 1 : 0
    clip: true

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    ColumnLayout {
        id: layout

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        width: Math.max(root.width, Tokens.sizes.dashboard.mediaSectionWidth)
        anchors.leftMargin: Tokens.padding.medium
        spacing: Tokens.spacing.medium

        RowLayout {
            Layout.bottomMargin: -Tokens.spacing.medium
            spacing: Tokens.spacing.medium
            z: 1

            MaterialIcon {
                Layout.topMargin: Math.round(fontInfo.pointSize * 0.12)
                text: "lyrics"
                fontStyle: Tokens.font.icon.medium
            }

            StyledText {
                Layout.fillWidth: true
                text: Tr.tr("Lyrics")
                font: Tokens.font.title.medium
            }

            LyricsInfo {}
        }

        LyricList {
            Layout.fillWidth: true
            Layout.fillHeight: true
        }

        PlayerSelector {
            Layout.alignment: Qt.AlignHCenter
            availableWidth: layout.width - Tokens.padding.medium
        }
    }
}
