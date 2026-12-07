pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.services

// Headphone-vs-speaker detection for the default (and any) output sink.
// Uses PipeWire node properties plus the active PulseAudio port (jack
// plug/unplug switches the port on the same sink), refreshed live via
// `pactl subscribe`.
Singleton {
    id: root

    // sink name -> active port name (lowercase)
    property var ports: ({})

    readonly property PwNode sink: Audio.sink
    readonly property bool headphones: isHeadphones(sink, ports)
    readonly property string outputIcon: {
        if (Audio.muted)
            return headphones ? "headset_off" : "no_sound";
        if (headphones)
            return "headphones";
        return Audio.volume >= 0.5 ? "volume_up" : Audio.volume > 0 ? "volume_down" : "volume_mute";
    }

    function isHeadphones(node: var, portMap: var): bool {
        if (!node)
            return false;
        const p = node.properties ?? {};
        const port = ((portMap ?? {})[node.name] ?? "").toLowerCase();
        if (/head(phone|set)|earphone|earbud/.test(port))
            return true;
        if (/speaker|hdmi|displayport|lineout|line-out|spdif/.test(port))
            return false;

        const ff = String(p["device.form-factor"] ?? p["device.form_factor"] ?? "").toLowerCase();
        if (/head(phone|set)|hands-?free|earphone|earbud/.test(ff))
            return true;

        const icon = [p["device.icon-name"], p["device.icon_name"], p["api.bluez5.icon"]].join(" ").toLowerCase();
        if (/head(phone|set)|hands-?free/.test(icon))
            return true;

        const text = [node.description, node.nickname, node.name, p["node.nick"]].join(" ").toLowerCase();
        if (/head(phone|set)|earphone|earbud|\bbuds?\b|airpods|airbud/.test(text))
            return true;

        if (/speaker|hdmi|displayport/.test(icon + " " + text))
            return false;

        // Any other Bluetooth audio sink (A2DP/HSP) is almost always headphones
        if (p["device.api"] === "bluez5" || String(node.name).startsWith("bluez_output"))
            return true;
        return false;
    }

    function iconFor(node: var): string {
        if (!node)
            return "speaker";
        const p = node.properties ?? {};
        const text = [node.description, node.name, p["node.nick"], p["device.icon_name"]].join(" ").toLowerCase();
        if (isHeadphones(node, ports))
            return "headphones";
        if (/hdmi|displayport|video-display/.test(text))
            return "tv";
        if (p["device.api"] === "bluez5" || String(node.name).startsWith("bluez_"))
            return "bluetooth_audio";
        return "speaker";
    }

    function sourceIconFor(node: var): string {
        if (!node)
            return "mic";
        const p = node.properties ?? {};
        if (p["device.api"] === "bluez5" || String(node.name).startsWith("bluez_"))
            return "headset_mic";
        return "mic";
    }

    Process {
        id: portQuery

        command: ["pactl", "--format=json", "list", "sinks"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const map = {};
                    for (const s of JSON.parse(text))
                        map[s.name] = (s.active_port ?? "").toLowerCase();
                    root.ports = map;
                } catch (e) {}
            }
        }
    }

    Timer {
        id: debounce

        interval: 200
        onTriggered: portQuery.running = true
    }

    Process {
        running: true
        command: ["pactl", "subscribe"]
        stdout: SplitParser {
            onRead: line => {
                if (/'(change|new|remove)' on (sink|card|server)/.test(line))
                    debounce.restart();
            }
        }
    }

    Component.onCompleted: portQuery.running = true
}
