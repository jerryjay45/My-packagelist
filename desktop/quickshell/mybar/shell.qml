//@ pragma UseQApplication
import Quickshell

ShellRoot {
    // top bar on every monitor
    Variants {
        model: Quickshell.screens

        Bar {
            required property var modelData
            screen: modelData
        }
    }

    // dock on every monitor
    Variants {
        model: Quickshell.screens

        Dock {
            required property var modelData
            screen: modelData
        }
    }

    // notification popups, on the first monitor
    Popups { screen: Quickshell.screens[0] }
}
