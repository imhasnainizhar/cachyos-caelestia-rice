pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config

Singleton {
    id: root

    property var gpus: []
    property int selectedIndex: 0
    property bool detecting: true
    property int refCount: 0

    readonly property var selectedGpu: (gpus && gpus.length > 0) ? (gpus[Math.min(selectedIndex, gpus.length - 1)] ?? gpus[0]) : null
    readonly property bool hasGpu: gpus.length > 0
    readonly property bool hasMultipleGpus: gpus.length > 1
    readonly property string name: selectedGpu?.name ?? ""
    readonly property real usage: selectedGpu?.usage ?? 0
    readonly property real temperature: selectedGpu?.temperature ?? 0

    function selectGpu(index: int): void {
        if (index >= 0 && index < gpus.length)
            selectedIndex = index;
    }

    function refresh(): void {
        if (!proc.running)
            proc.running = true;
    }

    Component.onCompleted: refresh()

    Timer {
        interval: GlobalConfig.dashboard.resourceUpdateInterval || 2000
        running: root.refCount > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Process {
        id: proc

        command: [Quickshell.env("HOME") + "/.local/bin/caelestia-gpu-stats"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text.trim() || "[]");
                    if (Array.isArray(parsed)) {
                        root.gpus = parsed;
                        if (root.selectedIndex >= parsed.length)
                            root.selectedIndex = 0;
                    }
                } catch (e) {
                    console.warn("GpuMonitor: failed to parse GPU stats:", e);
                }
                root.detecting = false;
            }
        }
    }
}
