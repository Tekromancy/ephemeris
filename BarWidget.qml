import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import qs.Ui

BarWidget {
    id: root
    moduleName: "com.tekromancy.ephemeris"

    // Bundled CLI path resolved relative to this plugin directory (no symlinks required)
    readonly property string cliPath: decodeURIComponent(
        Qt.resolvedUrl("bin/ephemeris").toString().replace(/^file:\/\//, "")
    )

    readonly property bool showSource: (!root.settings || root.settings.showSource === undefined)
        ? true : Boolean(root.settings.showSource)
    readonly property bool showTitle: (!root.settings || root.settings.showTitle === undefined)
        ? true : Boolean(root.settings.showTitle)
    readonly property int maxLength: (!root.settings || root.settings.maxLength === undefined)
        ? 34 : Math.max(8, Number(root.settings.maxLength))
    readonly property int autoSyncHours: (!root.settings || root.settings.autoSyncHours === undefined)
        ? 6 : Math.max(0, Number(root.settings.autoSyncHours))
    readonly property bool adaptOnSwitch: (!root.settings || root.settings.adaptOnSwitch === undefined)
        ? false : Boolean(root.settings.adaptOnSwitch)

    readonly property bool opened: panelLoader.item ? panelLoader.item.opened === true : false
    readonly property bool popoutSwitchClosing: panelLoader.item ? panelLoader.item.popoutSwitchClosing === true : false
    readonly property bool syncRunning: syncProc.running

    property var statusData: ({})
    property string labelText: "Ephemeris"
    property string tooltipContent: "Ephemeris Picture of the Day\nLeft-click: Observatory panel • Middle/Scroll: Cycle • Right-click: Menu"
    property double lastWheelMs: 0
    property double lastAutoSyncMs: 0

    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight

    function open() {
        if (panelLoader.item)
            panelLoader.item.open();
    }

    function close() {
        if (panelLoader.item)
            panelLoader.item.close();
    }

    function toggle() {
        if (panelLoader.item)
            panelLoader.item.toggle();
    }

    function closeForPopoutSwitch() {
        if (panelLoader.item)
            panelLoader.item.closeForPopoutSwitch();
    }

    function injectPanel() {
        if (!panelLoader.item)
            return;
        panelLoader.item.bar = root.bar;
        panelLoader.item.anchorItem = button;
        panelLoader.item.hostWidget = root;
    }

    onBarChanged: root.injectPanel()

    function buildStatusArgs() {
        var args = ["python3", root.cliPath, "bar-json", "--max-length", String(root.maxLength)]
        if (!root.showSource) args.push("--no-source")
        if (!root.showTitle) args.push("--no-title")
        return args
    }

    function refreshStatus() {
        if (statusProc.running) return
        statusProc.command = root.buildStatusArgs()
        statusProc.running = true
    }

    function runAction(subcmd) {
        if (actionProc.running) return
        actionProc.command = ["python3", root.cliPath, subcmd]
        actionProc.running = true
    }

    function stepWallpaper(direction) {
        if (actionProc.running) return
        var cmd = ["python3", root.cliPath, direction === "prev" ? "prev" : "next"]
        if (root.adaptOnSwitch) cmd.push("--adapt")
        actionProc.command = cmd
        actionProc.running = true
    }

    function toggleFavorite() {
        if (actionProc.running) return
        actionProc.command = ["python3", root.cliPath, "favorite", "--toggle"]
        actionProc.running = true
    }

    function selectWallpaper(filename) {
        if (actionProc.running || !filename) return
        var cmd = ["python3", root.cliPath, "set", String(filename)]
        if (root.adaptOnSwitch) cmd.push("--adapt")
        actionProc.command = cmd
        actionProc.running = true
    }

    function selectFavorite(filename) {
        if (actionProc.running || !filename) return
        var cmd = ["python3", root.cliPath, "apply-favorite", String(filename)]
        if (root.adaptOnSwitch) cmd.push("--adapt")
        actionProc.command = cmd
        actionProc.running = true
    }

    function triggerForceSync() {
        if (syncProc.running) return
        root.lastAutoSyncMs = Date.now()
        syncProc.command = ["python3", root.cliPath, "sync", "--force"]
        syncProc.running = true
    }

    function maybeAutoSync(needsSync) {
        if (root.autoSyncHours <= 0 || syncProc.running) return
        var now = Date.now()
        var intervalMs = root.autoSyncHours * 3600 * 1000
        if (needsSync || (root.lastAutoSyncMs > 0 && (now - root.lastAutoSyncMs) >= intervalMs)) {
            root.lastAutoSyncMs = now
            syncProc.command = ["python3", root.cliPath, "sync"]
            syncProc.running = true
        } else if (root.lastAutoSyncMs === 0) {
            root.lastAutoSyncMs = now
        }
    }

    Component.onCompleted: root.refreshStatus()

    onShowSourceChanged: root.refreshStatus()
    onShowTitleChanged: root.refreshStatus()
    onMaxLengthChanged: root.refreshStatus()

    Loader {
        id: panelLoader
        active: true
        source: Qt.resolvedUrl("Panel.qml")
        visible: false
        onLoaded: {
            root.injectPanel();
            Qt.callLater(root.injectPanel);
        }
    }

    // Poll active Omarchy wallpaper symlink every 5s (paused under fullscreen apps)
    Timer {
        id: pollTimer
        interval: 5000
        running: !root.underFullscreen
        repeat: true
        onTriggered: root.refreshStatus()
    }

    // Supervised timeout guards so short CLI helpers and background syncs never stall
    Timer {
        id: watchdogTimer
        interval: 15000
        running: statusProc.running || actionProc.running
        repeat: false
        onTriggered: {
            if (statusProc.running) statusProc.running = false
            if (actionProc.running) actionProc.running = false
        }
    }

    Timer {
        id: syncWatchdogTimer
        interval: 140000
        running: syncProc.running
        repeat: false
        onTriggered: {
            if (syncProc.running) syncProc.running = false
        }
    }

    Process {
        id: statusProc
        stdout: StdioCollector {
            id: statusOut
            waitForEnd: true
        }
        onExited: function(exitCode) {
            if (exitCode !== 0) return
            var rawText = statusOut.text || ""
            if (rawText.length > 65536) return
            var raw = rawText.trim()
            if (!raw) return
            try {
                var parsed = JSON.parse(raw)
                root.statusData = parsed
                if (parsed.label !== undefined) {
                    root.labelText = String(parsed.label)
                } else if (parsed.text !== undefined) {
                    root.labelText = String(parsed.text)
                }
                if (parsed.tooltip) {
                    root.tooltipContent = String(parsed.tooltip)
                }
                root.maybeAutoSync(Boolean(parsed.needs_sync))
            } catch (e) {
                // Retain last valid label on transient parse failure
            }
        }
    }

    Process {
        id: actionProc
        onExited: function(exitCode) {
            root.refreshStatus()
        }
    }

    Process {
        id: syncProc
        onExited: function(exitCode) {
            root.refreshStatus()
        }
    }

    WidgetButton {
        id: button
        anchors.fill: parent
        bar: root.bar
        text: (root.vertical || !root.showTitle || root.labelText.length === 0)
            ? "󰋩"
            : ("󰋩  " + root.labelText)
        tooltipText: root.tooltipContent
        onPressed: function(mouseButton) {
            if (mouseButton === Qt.LeftButton) {
                root.toggle()
            } else if (mouseButton === Qt.MiddleButton) {
                root.stepWallpaper("next")
            } else if (mouseButton === Qt.RightButton) {
                root.runAction("menu-or-info")
            }
        }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: function(event) {
            var now = Date.now()
            if (now - root.lastWheelMs < 350) return
            root.lastWheelMs = now
            if (event.angleDelta.y > 0) {
                root.stepWallpaper("prev")
            } else if (event.angleDelta.y < 0) {
                root.stepWallpaper("next")
            }
        }
    }
}
