pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.modules.bar as Bar

Region {
    id: root

    required property Bar.BarWrapper bar
    required property Panels panels
    required property var win

    readonly property real borderThickness: win.contentItem.Config.border.thickness
    readonly property real clampedThickness: win.hasMaximized ? Math.max(4, win.contentItem.Config.border.minThickness) : win.contentItem.Config.border.clampedThickness
    readonly property real leftEdge: win.hasMaximized ? Math.max(4, bar.clampedWidth) : bar.clampedWidth

    x: leftEdge + win.dragMaskPadding
    y: clampedThickness + win.dragMaskPadding
    width: win.width - leftEdge - clampedThickness - win.dragMaskPadding * 2
    height: win.height - clampedThickness * 2 - win.dragMaskPadding * 2
    intersection: Intersection.Xor

    R {
        panel: root.panels.dashboard
        y: 0
        height: panel.height * (1 - root.panels.dashboard.offsetScale) + root.borderThickness
    }

    R {
        panel: root.panels.launcher
        y: root.win.height - height
        height: panel.height * (1 - root.panels.launcher.offsetScale) + root.borderThickness
    }

    R {
        id: sessionRegion

        panel: root.panels.sessionWrapper
        x: root.win.width - width
        width: panel.width * (1 - root.panels.session.offsetScale) + root.borderThickness + sidebarRegion.width
    }

    R {
        id: sidebarRegion

        panel: root.panels.sidebar
        x: root.win.width - width
        width: panel.width * (1 - root.panels.sidebar.offsetScale) + root.borderThickness
    }

    R {
        panel: root.panels.osdWrapper
        x: root.win.width - width
        width: panel.width * (1 - root.panels.osd.offsetScale) + root.borderThickness + sessionRegion.width
    }

    R {
        panel: root.panels.notifications
        y: 0
        height: panel.height + root.borderThickness
    }

    R {
        panel: root.panels.utilities
        y: root.win.height - height
        height: panel.height * (1 - root.panels.utilities.offsetScale) + root.borderThickness
    }

    R {
        panel: root.panels.popoutsWrapper
        width: panel.width * (1 - root.panels.popoutsWrapper.offsetScale)
    }

    component R: Region {
        required property Item panel

        x: panel.x + root.bar.implicitWidth
        y: panel.y + root.borderThickness
        width: panel.width
        height: panel.height
        intersection: Intersection.Subtract
    }

    // Grok Bot 2026-12-08: let the bottom 16px pass through to the dock hot edge,
    // only across the dock's own width (centered), matching the dock's input mask.
    readonly property FileView dockWidthFile: FileView {
        path: `${Quickshell.env("HOME")}/.local/state/caelestia/dock-width`
        watchChanges: true
        onFileChanged: reload()
    }
    Region {
        readonly property real dockW: {
            const v = parseFloat(root.dockWidthFile.text());
            return isNaN(v) || v <= 0 ? 560 : v;
        }
        x: (root.win.width - dockW) / 2
        y: root.win.height - 16
        width: dockW
        height: 16
        // Combine (not Subtract): child regions shape the INNER rect, which is then Xor'd with the
        // window, so adding the dock strip to it is what leaves a real hole for the dock hot edge
        // (Subtract made it captured as soon as the edge strip got thin over maximized apps) (2026-12-14)
        intersection: Intersection.Combine
    }
}
