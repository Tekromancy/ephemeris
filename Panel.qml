import QtQuick
import Quickshell
import qs.Commons as Commons
import qs.Ui

Panel {
    id: root
    moduleName: "com.tekromancy.ephemeris"
    manageIpc: false
    property var anchorItem: null
    property var hostWidget: null
    property string viewMode: "today" // "today" | "favorites"

    readonly property var statusData: (root.hostWidget && root.hostWidget.statusData)
        ? root.hostWidget.statusData
        : ({})
    readonly property string photoTitle: String(statusData.title || "Ephemeris Picture of the Day")
    readonly property string photoSource: String(statusData.source_label || statusData.source || "Observatory")
    readonly property string photoDate: String(statusData.date || "")
    readonly property string photoResolution: String(statusData.resolution || "")
    readonly property string photoCredit: String(statusData.credit || "")
    readonly property string photoSummary: String(statusData.summary || "")
    readonly property string photoPath: String(statusData.image_path || "")
    readonly property string photoUrl: String(statusData.page_url || "")
    readonly property bool isFavorited: Boolean(statusData.is_favorited)
    readonly property bool isSyncing: Boolean(root.hostWidget && root.hostWidget.syncRunning)
    readonly property var lineupModel: Array.isArray(statusData.lineup) ? statusData.lineup : []
    readonly property var favoritesModel: Array.isArray(statusData.favorites) ? statusData.favorites : []

    function open() {
        if (root.hostWidget)
            root.hostWidget.refreshStatus();
        root.controller.show();
    }

    function close() {
        root.controller.hide();
    }

    function toggle() {
        if (root.opened)
            root.close();
        else
            root.open();
    }

    function switchPanel(direction) {
        if (root.bar && typeof root.bar.switchPanelFrom === "function")
            return root.bar.switchPanelFrom(root.hostWidget || root, direction);
        return false;
    }

    KeyboardPanel {
        id: panel
        anchorItem: root.anchorItem
        owner: root.hostWidget || root
        bar: root.bar
        open: root.opened
        focusTarget: keyCatcher
        contentWidth: panel.fittedContentWidth(Commons.Style.space(368))
        contentHeight: panel.fittedContentHeight(content.implicitHeight)

        PanelKeyCatcher {
            id: keyCatcher
            anchors.fill: parent
            onCloseRequested: root.close()
            onTabRequested: function(direction) {
                root.switchPanel(direction);
            }
            Keys.onPressed: function(event) {
                if (!root.hostWidget) return;
                if (event.key === Qt.Key_Left || event.key === Qt.Key_H) {
                    root.hostWidget.stepWallpaper("prev");
                    event.accepted = true;
                } else if (event.key === Qt.Key_Right || event.key === Qt.Key_L) {
                    root.hostWidget.stepWallpaper("next");
                    event.accepted = true;
                } else if (event.key === Qt.Key_F) {
                    root.hostWidget.toggleFavorite();
                    event.accepted = true;
                } else if (event.key === Qt.Key_O && root.photoUrl.length > 0) {
                    root.hostWidget.runAction("open");
                    event.accepted = true;
                } else if (event.key === Qt.Key_S && !root.isSyncing) {
                    root.hostWidget.triggerForceSync();
                    event.accepted = true;
                } else if (event.key === Qt.Key_T && root.photoPath.length > 0) {
                    root.hostWidget.runAction("adapt");
                    event.accepted = true;
                } else if (event.key === Qt.Key_R) {
                    root.hostWidget.runAction("reset-colors");
                    event.accepted = true;
                } else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9) {
                    var slotIdx = event.key - Qt.Key_1;
                    var list = (root.viewMode === "favorites") ? root.favoritesModel : root.lineupModel;
                    if (slotIdx >= 0 && slotIdx < list.length && list[slotIdx] && list[slotIdx].filename) {
                        if (root.viewMode === "favorites")
                            root.hostWidget.selectFavorite(String(list[slotIdx].filename));
                        else
                            root.hostWidget.selectWallpaper(String(list[slotIdx].filename));
                        event.accepted = true;
                    }
                }
            }

            Column {
                id: content
                width: parent.width
                spacing: Commons.Style.space(10)

                // Header badge row: Source pill + Date & Resolution
                Row {
                    width: parent.width
                    spacing: Commons.Style.space(8)

                    Rectangle {
                        height: Commons.Style.space(22)
                        width: Math.min(parent.width * 0.58, sourceBadgeText.implicitWidth + Commons.Style.space(16))
                        radius: height / 2
                        color: Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, 0.18)
                        border.width: 1
                        border.color: Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, 0.42)

                        Text {
                            id: sourceBadgeText
                            anchors.centerIn: parent
                            width: parent.width - Commons.Style.space(12)
                            text: "󰋩  " + root.photoSource
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignHCenter
                            color: Commons.Color.accent
                            font.bold: true
                            font.pixelSize: Commons.Style.font.caption
                            font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: [root.photoDate, root.photoResolution].filter(Boolean).join(" · ")
                        textFormat: Text.PlainText
                        color: root.barForeground
                        opacity: 0.62
                        font.pixelSize: Commons.Style.font.caption
                        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
                    }
                }

                // Local active wallpaper preview card (strictly local file:// only, bounded 640x360 decode)
                Rectangle {
                    visible: root.photoPath.length > 0
                    width: parent.width
                    height: Math.round(width * 9 / 16)
                    radius: Commons.Style.space(10)
                    clip: true
                    color: Qt.rgba(root.barForeground.r, root.barForeground.g, root.barForeground.b, 0.08)
                    border.width: 1
                    border.color: Qt.rgba(root.barForeground.r, root.barForeground.g, root.barForeground.b, 0.14)

                    Image {
                        anchors.fill: parent
                        anchors.margins: 1
                        source: root.photoPath.startsWith("/") ? ("file://" + root.photoPath) : ""
                        sourceSize.width: 640
                        sourceSize.height: 360
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: false
                    }
                }

                // Photo Title
                Text {
                    width: parent.width
                    text: root.photoTitle
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    color: root.barForeground
                    font.bold: true
                    font.pixelSize: Commons.Style.font.subtitle
                    font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
                }

                // Photographer / Observatory Credit
                Text {
                    visible: root.photoCredit.length > 0
                    width: parent.width
                    text: "© " + root.photoCredit
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    color: root.barForeground
                    opacity: 0.72
                    font.pixelSize: Commons.Style.font.caption
                    font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
                }

                // Daily Story Summary Excerpt
                Text {
                    visible: root.photoSummary.length > 0
                    width: parent.width
                    text: root.photoSummary
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    color: root.barForeground
                    opacity: 0.60
                    font.pixelSize: Commons.Style.font.caption
                    font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
                }

                // Mode Switcher Tabs: Today's Lineup vs Archived Favorites Vault
                Row {
                    visible: root.lineupModel.length > 1 || root.favoritesModel.length > 0
                    width: parent.width
                    spacing: Commons.Style.space(6)

                    Repeater {
                        model: [
                            { key: "today", label: "Today (" + root.lineupModel.length + ")" },
                            { key: "favorites", label: "󰋑 Favorites (" + root.favoritesModel.length + ")" }
                        ]

                        Rectangle {
                            readonly property bool selected: root.viewMode === modelData.key
                            height: Commons.Style.space(22)
                            width: tabText.implicitWidth + Commons.Style.space(16)
                            radius: Commons.Style.space(6)
                            color: selected
                                ? Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, 0.20)
                                : Qt.rgba(root.barForeground.r, root.barForeground.g, root.barForeground.b, 0.06)
                            border.width: 1
                            border.color: selected
                                ? Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, 0.45)
                                : "transparent"

                            Text {
                                id: tabText
                                anchors.centerIn: parent
                                text: modelData.label
                                textFormat: Text.PlainText
                                color: parent.selected ? Commons.Color.accent : root.barForeground
                                opacity: parent.selected ? 1.0 : 0.72
                                font.bold: parent.selected
                                font.pixelSize: Commons.Style.font.caption
                                font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.viewMode = modelData.key
                            }
                        }
                    }
                }

                // Empty Favorites Hint
                Text {
                    visible: root.viewMode === "favorites" && root.favoritesModel.length === 0
                    width: parent.width
                    text: "No favorites archived yet — click Favorite (or press F) to save keepers to ~/Pictures/Ephemeris/."
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                    color: root.barForeground
                    opacity: 0.58
                    font.pixelSize: Commons.Style.font.caption
                    font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
                }

                // Quick-Jump Pills (Today's Lineup OR Saved Favorites Vault)
                Flow {
                    readonly property var activeList: root.viewMode === "favorites" ? root.favoritesModel : root.lineupModel
                    visible: activeList.length > 0
                    width: parent.width
                    spacing: Commons.Style.space(6)

                    Repeater {
                        model: parent.activeList

                        Rectangle {
                            id: chipRect
                            readonly property bool isCurrent: Boolean(modelData && modelData.active)
                            height: Commons.Style.space(24)
                            width: Math.min(content.width, chipLabel.implicitWidth + Commons.Style.space(16))
                            radius: height / 2
                            color: isCurrent
                                ? Commons.Color.accent
                                : (chipMouse.containsMouse
                                    ? Qt.rgba(root.barForeground.r, root.barForeground.g, root.barForeground.b, 0.16)
                                    : Qt.rgba(root.barForeground.r, root.barForeground.g, root.barForeground.b, 0.08))

                            Text {
                                id: chipLabel
                                anchors.centerIn: parent
                                width: Math.min(content.width - Commons.Style.space(16), implicitWidth)
                                elide: Text.ElideRight
                                text: root.viewMode === "favorites"
                                    ? String((modelData.source || "Fav") + ": " + (modelData.title || "Photo"))
                                    : String((index + 1) + " · " + (modelData.source || "Photo"))
                                textFormat: Text.PlainText
                                color: chipRect.isCurrent ? Commons.Color.background : root.barForeground
                                font.bold: chipRect.isCurrent
                                font.pixelSize: Commons.Style.font.caption
                                font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
                            }

                            MouseArea {
                                id: chipMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.hostWidget && modelData && modelData.filename) {
                                        if (root.viewMode === "favorites")
                                            root.hostWidget.selectFavorite(String(modelData.filename));
                                        else
                                            root.hostWidget.selectWallpaper(String(modelData.filename));
                                    }
                                }
                            }
                        }
                    }
                }

                // Primary Controls Grid: Prev | Next | Favorite | Story | Sync | Tint
                Grid {
                    width: parent.width
                    columns: 3
                    spacing: Commons.Style.space(6)

                    readonly property real cellWidth: Math.floor((width - spacing * 2) / 3)

                    Repeater {
                        model: [
                            { icon: "󰒮", label: "Prev", cmd: "prev-step", enabled: true },
                            { icon: "󰒭", label: "Next", cmd: "next-step", enabled: true },
                            { icon: root.isFavorited ? "󰋑" : "󰋕", label: root.isFavorited ? "Saved" : "Favorite", cmd: "fav-toggle", enabled: root.photoPath.length > 0 },
                            { icon: "󰖟", label: "Story", cmd: "open", enabled: root.photoUrl.length > 0 },
                            { icon: "󰑐", label: root.isSyncing ? "Syncing…" : "Sync", cmd: "sync-force", enabled: !root.isSyncing },
                            { icon: "󰏘", label: "Tint", cmd: "adapt", enabled: root.photoPath.length > 0 }
                        ]

                        Rectangle {
                            width: parent.cellWidth
                            height: Commons.Style.space(30)
                            radius: Commons.Style.space(7)
                            opacity: modelData.enabled ? 1.0 : 0.42
                            color: actionMouse.containsMouse && modelData.enabled
                                ? Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, 0.22)
                                : Qt.rgba(root.barForeground.r, root.barForeground.g, root.barForeground.b, 0.09)
                            border.width: 1
                            border.color: actionMouse.containsMouse && modelData.enabled
                                ? Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, 0.48)
                                : Qt.rgba(root.barForeground.r, root.barForeground.g, root.barForeground.b, 0.14)

                            Text {
                                anchors.centerIn: parent
                                text: modelData.icon + "  " + modelData.label
                                textFormat: Text.PlainText
                                color: root.barForeground
                                font.pixelSize: Commons.Style.font.caption
                                font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
                            }

                            MouseArea {
                                id: actionMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: modelData.enabled
                                cursorShape: modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    if (!root.hostWidget) return;
                                    if (modelData.cmd === "sync-force") {
                                        root.hostWidget.triggerForceSync();
                                    } else if (modelData.cmd === "fav-toggle") {
                                        root.hostWidget.toggleFavorite();
                                    } else if (modelData.cmd === "prev-step") {
                                        root.hostWidget.stepWallpaper("prev");
                                    } else if (modelData.cmd === "next-step") {
                                        root.hostWidget.stepWallpaper("next");
                                    } else {
                                        root.hostWidget.runAction(modelData.cmd);
                                    }
                                }
                            }
                        }
                    }
                }

                // Subtle keyboard shortcut hint bar + Reset Palette action
                Row {
                    width: parent.width
                    spacing: Commons.Style.space(6)

                    Text {
                        width: parent.width - resetBtn.width - Commons.Style.space(6)
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Keys: ←/→ cycle · 1–9 slot · F fav · O story · S sync · T tint"
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: root.barForeground
                        opacity: 0.46
                        font.pixelSize: Commons.Style.font.caption
                        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
                    }

                    Rectangle {
                        id: resetBtn
                        height: Commons.Style.space(20)
                        width: resetLabel.implicitWidth + Commons.Style.space(12)
                        radius: Commons.Style.space(5)
                        color: resetMouse.containsMouse
                            ? Qt.rgba(root.barForeground.r, root.barForeground.g, root.barForeground.b, 0.16)
                            : "transparent"

                        Text {
                            id: resetLabel
                            anchors.centerIn: parent
                            text: "󰁯 Reset Tint"
                            textFormat: Text.PlainText
                            color: root.barForeground
                            opacity: resetMouse.containsMouse ? 0.90 : 0.56
                            font.pixelSize: Commons.Style.font.caption
                            font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
                        }

                        MouseArea {
                            id: resetMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.hostWidget)
                                    root.hostWidget.runAction("reset-colors");
                            }
                        }
                    }
                }
            }
        }
    }
}
