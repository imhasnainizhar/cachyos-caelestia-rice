pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Scope {
    id: drawersRoot

    property bool hideBarForCapture: false

    Timer {
        id: captureRestoreTimer
        interval: 1500
        repeat: false
        onTriggered: drawersRoot.hideBarForCapture = false
    }

    IpcHandler {
        target: "capturebar"

        function hide(ms: int): void {
            drawersRoot.hideBarForCapture = true;
            captureRestoreTimer.interval = ms > 0 ? ms : 1500;
            captureRestoreTimer.restart();
        }

        function show(): void {
            captureRestoreTimer.stop();
            drawersRoot.hideBarForCapture = false;
        }
    }

    Variants {
        model: Screens.screens

        Scope {
            id: scope

            required property ShellScreen modelData

            Exclusions {
                screen: scope.modelData
                bar: content.bar
            }

            ContentWindow {
                id: content

                screen: scope.modelData
            }

            Connections {
                target: drawersRoot

                function onHideBarForCaptureChanged(): void {
                    content.bar.suppressForCapture = drawersRoot.hideBarForCapture;
                    if (drawersRoot.hideBarForCapture) {
                        content.bar.isHovered = false;
                        const st = ShellState.forScreen(scope.modelData);
                        if (st) {
                            st.bar = false;
                            st.sidebar = false;
                            st.utilities = false;
                            st.dashboard = false;
                            st.launcher = false;
                        }
                        content.bar.popouts.hasCurrent = false;
                    }
                }
            }
        }
    }
}
