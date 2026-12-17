pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Night light via hyprsunset (4500K). gammastep cannot tint this screen:
// Hyprland rejects zwlr_gamma_control for eDP-1. Always starts OFF.
Singleton {
    id: root

    property bool enabled: false

    Process {
        id: sunset

        command: ["hyprsunset", "-t", "4500"]
        running: root.enabled
    }

    IpcHandler {
        function isEnabled(): bool {
            return root.enabled;
        }

        function toggle(): void {
            root.enabled = !root.enabled;
        }

        function enable(): void {
            root.enabled = true;
        }

        function disable(): void {
            root.enabled = false;
        }

        target: "nightLight"
    }
}
