pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components.misc

Scope {
    id: root

    property alias lock: lock
    property bool instantLock: false

    function lockNormal(): void {
        root.instantLock = false;
        lock.locked = true;
    }

    function lockInstant(): void {
        root.instantLock = true;
        lock.locked = true;
    }

    function unlock(): void {
        lock.unlock();
    }

    WlSessionLock {
        id: lock

        signal unlock

        onLockedChanged: {
            if (!locked)
                root.instantLock = false;
            Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/caelestia-lock-hook", locked ? "lock" : "unlock"]);
        }

        LockSurface {
            lock: lock
            pam: pam
            instant: root.instantLock
        }
    }

    Pam {
        id: pam

        lock: lock
    }

    Loader {
        asynchronous: true
        active: Quickshell.screens.length > 0
        onLoaded: active = false

        // Force a load of a screencopy so the one in the lock works
        // My guess is the ICC backend loads async on first request, which if the lock is
        // the first request it fails to capture (because it's async and the compositor
        // refuses capture when locked)
        sourceComponent: ScreencopyView {
            captureSource: Quickshell.screens[0] ?? null
        }
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "lock"
        description: "Lock the current session"
        onPressed: root.lockNormal()
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "unlock"
        description: "Unlock the current session"
        onPressed: root.unlock()
    }

    IpcHandler {
        function lock(): void {
            root.lockNormal();
        }

        function lockInstant(): void {
            root.lockInstant();
        }

        function unlock(): void {
            root.unlock();
        }

        function isLocked(): bool {
            return lock.locked;
        }

        target: "lock"
    }
}
