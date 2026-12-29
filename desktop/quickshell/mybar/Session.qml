pragma Singleton
import Quickshell

// which compositor is running, and the actions that differ between them
Singleton {
    readonly property string name: {
        const desktop = (Quickshell.env("XDG_CURRENT_DESKTOP") ?? "").toLowerCase();
        if (desktop.includes("kde")) return "kde";
        if (desktop.includes("hyprland")) return "hyprland";
        if (desktop.includes("mango")) return "mango";
        if (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")) return "hyprland";
        if (Quickshell.env("MANGO_INSTANCE_SIGNATURE")) return "mango";
        return "other";
    }
    readonly property bool kde: name === "kde"

    function settingsCommand(page) {
        if (kde) return ["kcmshell6", page === "network" ? "kcm_networkmanagement" : "kcm_bluetooth"];
        return page === "network" ? ["nm-connection-editor"] : ["blueman-manager"];
    }

    // action is "logout", "reboot" or "off"
    function endCommand(action) {
        if (kde) {
            const method = { logout: "logout", reboot: "logoutAndReboot", off: "logoutAndShutdown" }[action];
            return ["busctl", "--user", "call", "org.kde.Shutdown", "/Shutdown", "org.kde.Shutdown", method];
        }
        if (action === "reboot") return ["systemctl", "reboot"];
        if (action === "off") return ["systemctl", "poweroff"];
        return ["sh", "-c", "loginctl terminate-session \"$XDG_SESSION_ID\""];
    }
}
