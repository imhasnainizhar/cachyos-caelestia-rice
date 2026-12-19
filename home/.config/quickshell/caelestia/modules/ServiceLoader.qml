import QtQuick
import Quickshell
import Caelestia.Config
import Caelestia.Services
import qs.services

Scope {
    Component.onCompleted: {
        // Force certain singletons to load on shell init instead of lazily

        IdleInhibitor;
        GameMode;
        Notifs;
        Players;
        Brightness;
        Weather.reload();

        if (GlobalConfig.utilities.vpn.enabled)
            VPN;
    }

    // Keep network history recording continuously (even while the dashboard is closed)
    // so the Performance tab network graph is accurate the moment it opens.
    ServiceRef {
        service: NetworkUsage
    }
}
