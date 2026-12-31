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
        contentWidth: panel.fittedContentWidth(Commons.Style.space(356))
        contentHeight: panel.fittedContentHeight(content.implicitHeight)

        PanelKeyCatcher {
            id: keyCatcher
            anchors.fill: parent
            onCloseRequested: root.close()
            onTabRequested: function(direction) {
                root.switchPanel(direction);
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
                        width: Math.min(parent.width * 0.62, sourceBadgeText.implicitWidth + Commons.Style.space(16))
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

                // Local active wallpaper preview card (strictly local file:// only, bounded sourceSize)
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
                    maximumLineCount: 4
                    elide: Text.ElideRight
                    color: root.barForeground
                    opacity: 0.60
                    font.pixelSize: Commons.Style.font.caption
                    font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
                }

                // Today's Lineup Quick-Jump Pills (Bing, NASA APOD, NASA IOTD, Wikimedia, ESA/Webb, ArtIC...)
                Flow {
                    visible: root.lineupModel.length > 1
                    width: parent.width
                    spacing: Commons.Style.space(6)

                    Repeater {
                        model: root.lineupModel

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
                                text: String((index + 1) + " · " + (modelData.source || "Photo"))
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
                                        root.hostWidget.selectWallpaper(String(modelData.filename));
                                    }
                                }
                            }
                        }
                    }
                }

                // Primary Controls Row: Prev | Next | Favorite | Story | Sync | Tint
                Grid {
                    width: parent.width
                    columns: 3
                    spacing: Commons.Style.space(6)

                    readonly property real cellWidth: Math.floor((width - spacing * 2) / 3)

                    Repeater {
                        model: [
                            { icon: "󰒮", label: "Prev", cmd: "prev", enabled: true },
                            { icon: "󰒭", label: "Next", cmd: "next", enabled: true },
                            { icon: root.isFavorited ? "󰋑" : "󰋕", label: root.isFavorited ? "Saved" : "Favorite", cmd: "favorite", enabled: root.photoPath.length > 0 },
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
                                    } else {
                                        root.hostWidget.runAction(modelData.cmd);
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
