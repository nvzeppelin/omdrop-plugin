import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Dialogs
import QtQuick.Layouts

ApplicationWindow {
    id: root
    width: 520
    height: 760
    minimumWidth: 430
    minimumHeight: 600
    visible: true
    title: qsTr("Omdrop")
    color: "#111318"
    Material.theme: Material.Dark
    Material.accent: "#77d6a5"

    property bool showingPeers: false
    property bool resolveNamesPending: false
    property string selectedWindow: "10m"
    onClosing: function(close) {
        if (backend.trayAvailable) {
            close.accepted = false
            hide()
        }
    }
    onVisibleChanged: if (!visible) backend.cancelPeerScan()

    Component.onCompleted: {
        backend.refresh()
    }

    Timer {
        interval: 3000
        repeat: true
        running: root.visible
        onTriggered: backend.refresh()
    }
    Timer {
        interval: 5000
        repeat: true
        running: root.showingPeers && root.visible
        onTriggered: {
            if (root.resolveNamesPending && backend.status.receiving) {
                root.resolveNamesPending = false
                backend.refreshPeers(true)
            } else {
                backend.refreshPeers(false)
            }
        }
    }
    Connections {
        target: backend
        function onStatusChanged(status) {
            if (root.showingPeers && root.resolveNamesPending && status.receiving) {
                root.resolveNamesPending = false
                backend.refreshPeers(true)
            }
        }
    }

    ScrollView {
        anchors.fill: parent
        clip: true
        ScrollBar.vertical.policy: ScrollBar.AsNeeded

        ColumnLayout {
            width: parent.width - 40
            x: 20
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 20
                spacing: 12

                Rectangle {
                    width: 42
                    height: 42
                    radius: 13
                    color: "#20242c"
                    Text {
                        anchors.centerIn: parent
                        text: "⌁"
                        color: "#e5e9f0"
                        font.pixelSize: 28
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Label {
                        text: "Omdrop"
                        color: "#f4f6fb"
                        font.pixelSize: 22
                        font.bold: true
                    }
                    Label {
                        text: backend.status.name || qsTr("AirDrop for Linux")
                        color: "#a7adba"
                        font.pixelSize: 13
                    }
                }
                Switch {
                    checked: !!backend.status.receiving
                    enabled: !backend.busy
                    onClicked: backend.setReceiving(checked, root.selectedWindow)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: backend.sending
                Label {
                    Layout.fillWidth: true
                    text: qsTr("Sending transfer…")
                    color: "#c5cad3"
                }
                Button {
                    text: qsTr("Cancel")
                    onClicked: backend.cancelSend()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: statusColumn.implicitHeight + 28
                radius: 18
                color: "#1a1d24"
                border.color: "#292e38"

                ColumnLayout {
                    id: statusColumn
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 10
                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            Layout.fillWidth: true
                            text: backend.status.receiving
                                  ? (backend.status.visible === true ? qsTr("Visible to nearby devices")
                                     : backend.status.visible === false ? qsTr("Receiving, radio not visible yet")
                                                                        : qsTr("Radio support is unavailable"))
                                  : qsTr("Not receiving")
                            color: backend.status.receiving ? "#a4e0bd" : "#b3b8c2"
                            font.pixelSize: 15
                            font.bold: true
                            wrapMode: Text.WordWrap
                        }
                        Button {
                            text: backend.status.receiving ? qsTr("Turn off") : qsTr("Turn on")
                            onClicked: backend.setReceiving(!backend.status.receiving,
                                                            root.selectedWindow)
                        }
                    }
                    Label {
                        visible: !!backend.status.reason
                        Layout.fillWidth: true
                        text: backend.status.reason || ""
                        color: "#eab978"
                        wrapMode: Text.WordWrap
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            text: qsTr("Visible for")
                            color: "#c5cad3"
                        }
                        ComboBox {
                            id: windowChoice
                            Layout.fillWidth: true
                            model: [
                                { label: qsTr("10 minutes"), value: "10m" },
                                { label: qsTr("30 minutes"), value: "30m" },
                                { label: qsTr("1 hour"), value: "1h" },
                                { label: qsTr("Until turned off"), value: "forever" },
                                { label: qsTr("Until one file arrives"), value: "once" }
                            ]
                            textRole: "label"
                            onActivated: {
                                root.selectedWindow = model[index].value
                                if (backend.status.receiving)
                                    backend.setReceiving(true, root.selectedWindow)
                            }
                            Component.onCompleted: currentIndex = 0
                        }
                        Label {
                            text: backend.status.remaining > 0
                                  ? qsTr("%1 min left").arg(Math.ceil(backend.status.remaining / 60))
                                  : ""
                            color: "#98a0ad"
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            text: qsTr("Receive from")
                            color: "#c5cad3"
                        }
                        ComboBox {
                            Layout.fillWidth: true
                            model: [
                                { label: qsTr("Everyone"), value: "everyone" },
                                { label: qsTr("Contacts only"), value: "contacts" }
                            ]
                            textRole: "label"
                            currentIndex: backend.status.visibility === "contacts" ? 1 : 0
                            onActivated: backend.setVisibility(model[index].value)
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Label {
                    Layout.fillWidth: true
                    text: qsTr("Send to a nearby device")
                    color: "#f0f2f7"
                    font.pixelSize: 17
                    font.bold: true
                }
                Button {
                    text: root.showingPeers ? qsTr("Stop scan") : qsTr("Find devices")
                    onClicked: {
                        root.showingPeers = !root.showingPeers
                        if (root.showingPeers) {
                            if (backend.status.receiving)
                                backend.refreshPeers(true)
                            else {
                                root.resolveNamesPending = true
                                backend.setReceiving(true, root.selectedWindow)
                            }
                        } else {
                            root.resolveNamesPending = false
                            backend.cancelPeerScan()
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                visible: root.showingPeers
                implicitHeight: Math.max(190, radarColumn.implicitHeight + 24)
                radius: 18
                color: "#1a1d24"
                border.color: "#292e38"

                ColumnLayout {
                    id: radarColumn
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8
                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        width: 190
                        height: 190
                        Canvas {
                            id: radar
                            anchors.fill: parent
                            property var devices: backend.peers
                            property real sweepAngle: 0
                            onDevicesChanged: requestPaint()
                            onSweepAngleChanged: requestPaint()
                            NumberAnimation on sweepAngle {
                                from: 0
                                to: 360
                                duration: 4000
                                loops: Animation.Infinite
                                running: root.showingPeers && backend.status.receiving
                            }
                            onPaint: {
                                const ctx = getContext("2d")
                                ctx.clearRect(0, 0, width, height)
                                const cx = width / 2
                                const cy = height / 2
                                const radius = Math.min(width, height) * 0.43
                                ctx.strokeStyle = "#596171"
                                ctx.globalAlpha = 0.45
                                for (let ring = 1; ring <= 3; ring++) {
                                    ctx.beginPath()
                                    ctx.arc(cx, cy, radius * ring / 3, 0, Math.PI * 2)
                                    ctx.stroke()
                                }
                                ctx.beginPath()
                                ctx.moveTo(cx - radius, cy)
                                ctx.lineTo(cx + radius, cy)
                                ctx.moveTo(cx, cy - radius)
                                ctx.lineTo(cx, cy + radius)
                                ctx.stroke()
                                ctx.globalAlpha = 1
                                ctx.fillStyle = "#72d3a0"
                                ctx.beginPath()
                                ctx.arc(cx, cy, 4, 0, Math.PI * 2)
                                ctx.fill()
                                const sweep = sweepAngle * Math.PI / 180
                                ctx.globalAlpha = 0.8
                                ctx.strokeStyle = "#72d3a0"
                                ctx.beginPath()
                                ctx.moveTo(cx, cy)
                                ctx.lineTo(cx + Math.sin(sweep) * radius,
                                           cy - Math.cos(sweep) * radius)
                                ctx.stroke()
                                ctx.globalAlpha = 1
                                for (let i = 0; i < devices.length; i++) {
                                    const peer = devices[i]
                                    let hash = 0
                                    for (let j = 0; j < peer.mac.length; j++)
                                        hash = (hash * 31 + peer.mac.charCodeAt(j)) >>> 0
                                    const angle = (hash % 360) * Math.PI / 180
                                    const strength = typeof peer.rssi === "number"
                                                      ? Math.max(0, Math.min(1, (peer.rssi + 90) / 60))
                                                      : 0.1
                                    const distance = radius * (0.9 - strength * 0.58)
                                    ctx.beginPath()
                                    ctx.arc(cx + Math.cos(angle) * distance,
                                            cy + Math.sin(angle) * distance,
                                            4 + strength * 2, 0, Math.PI * 2)
                                    ctx.fill()
                                }
                            }
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        text: qsTr("Finding device names briefly announces this computer over Bluetooth.")
                        color: "#9299a6"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                    Repeater {
                        model: backend.peers
                        delegate: Button {
                            required property var modelData
                            Layout.fillWidth: true
                            text: (modelData.name || modelData.mac)
                                  + (modelData.rssi !== null ? "   " + modelData.rssi + " dBm" : "")
                            onClicked: backend.sendTo(modelData.mac)
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        visible: backend.peers.length === 0
                        text: qsTr("No nearby devices found yet. Keep Omdrop on and try again.")
                        color: "#a7adba"
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Label {
                    Layout.fillWidth: true
                    text: qsTr("Received")
                    color: "#f0f2f7"
                    font.pixelSize: 17
                    font.bold: true
                }
                Button {
                    text: qsTr("Refresh")
                    onClicked: backend.refresh()
                }
            }
            Repeater {
                model: backend.received
                delegate: Button {
                    required property var modelData
                    Layout.fillWidth: true
                    text: modelData.path.split("/").pop()
                    onClicked: backend.openReceived(modelData.path)
                }
            }
            Label {
                Layout.fillWidth: true
                visible: backend.received.length === 0
                text: qsTr("New transfers will appear here.")
                color: "#9299a6"
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: settingsColumn.implicitHeight + 28
                radius: 18
                color: "#1a1d24"
                border.color: "#292e38"
                ColumnLayout {
                    id: settingsColumn
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 10
                    Label {
                        text: qsTr("Settings")
                        color: "#f0f2f7"
                        font.pixelSize: 17
                        font.bold: true
                    }
                    Label { text: qsTr("Name"); color: "#c5cad3" }
                    RowLayout {
                        Layout.fillWidth: true
                        TextField {
                            id: nameField
                            Layout.fillWidth: true
                            text: backend.status.name || ""
                            placeholderText: qsTr("Computer name")
                            onAccepted: backend.setName(text)
                        }
                        Button {
                            text: qsTr("Save")
                            onClicked: backend.setName(nameField.text)
                        }
                    }
                    Label { text: qsTr("Save received files to"); color: "#c5cad3" }
                    RowLayout {
                        Layout.fillWidth: true
                        TextField {
                            id: directoryField
                            Layout.fillWidth: true
                            text: backend.status.dir || ""
                            placeholderText: qsTr("~/Downloads")
                            onAccepted: backend.setDirectory(text)
                        }
                        Button {
                            text: qsTr("Choose…")
                            onClicked: folderDialog.open()
                        }
                        Button {
                            text: qsTr("Save")
                            onClicked: backend.setDirectory(directoryField.text)
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            Layout.fillWidth: true
                            text: qsTr("Ask before receiving")
                            color: "#c5cad3"
                        }
                        Switch {
                            checked: backend.status.receive_mode === "ask"
                            onClicked: backend.setReceiveMode(checked ? "ask" : "auto")
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            Layout.fillWidth: true
                            text: qsTr("Open received links")
                            color: "#c5cad3"
                        }
                        ComboBox {
                            Layout.fillWidth: true
                            model: [
                                { label: qsTr("Never"), value: "never" },
                                { label: qsTr("From contacts"), value: "contacts" },
                                { label: qsTr("Always"), value: "always" }
                            ]
                            textRole: "label"
                            currentIndex: backend.status.open_links === "always" ? 2
                                          : backend.status.open_links === "contacts" ? 1 : 0
                            onActivated: backend.setOpenLinks(model[index].value)
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            Layout.fillWidth: true
                            text: qsTr("Radar sounds")
                            color: "#c5cad3"
                        }
                        Switch {
                            checked: backend.status.sound !== false
                            onClicked: backend.setSound(checked)
                        }
                    }
                    Label {
                        text: qsTr("Known senders")
                        color: "#f0f2f7"
                        font.bold: true
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        TextField {
                            id: senderField
                            Layout.fillWidth: true
                            placeholderText: qsTr("Apple ID email or phone")
                            onAccepted: {
                                if (text.trim().length) {
                                    backend.addSender(text.trim())
                                    text = ""
                                }
                            }
                        }
                        Button {
                            text: qsTr("Add")
                            onClicked: {
                                if (senderField.text.trim().length) {
                                    backend.addSender(senderField.text.trim())
                                    senderField.text = ""
                                }
                            }
                        }
                    }
                    Repeater {
                        model: backend.senders
                        delegate: RowLayout {
                            required property string modelData
                            Layout.fillWidth: true
                            Label {
                                Layout.fillWidth: true
                                text: modelData
                                color: "#c5cad3"
                            }
                            Button {
                                text: qsTr("Remove")
                                onClicked: backend.removeSender(modelData)
                            }
                        }
                    }
                }
            }

            Button {
                Layout.fillWidth: true
                visible: !backend.setup
                text: backend.busy ? qsTr("Setting up…") : qsTr("Set up Omdrop for this desktop")
                enabled: !backend.busy
                onClicked: backend.setupDesktop()
            }

            Rectangle {
                Layout.fillWidth: true
                visible: backend.error.length > 0
                implicitHeight: errorRow.implicitHeight + 18
                radius: 12
                color: "#382521"
                RowLayout {
                    id: errorRow
                    anchors.fill: parent
                    anchors.margins: 9
                    Label {
                        Layout.fillWidth: true
                        text: backend.error
                        color: "#ffb5a5"
                        wrapMode: Text.WordWrap
                    }
                    ToolButton {
                        text: "×"
                        onClicked: backend.dismissError()
                    }
                }
            }

            Label {
                Layout.fillWidth: true
                Layout.bottomMargin: 20
                text: qsTr("A compatible radio backend and supported Wi-Fi hardware are required. Omdrop does not make unsupported adapters AirDrop-compatible.")
                color: "#8e95a2"
                font.pixelSize: 12
                wrapMode: Text.WordWrap
            }
        }
    }

    FolderDialog {
        id: folderDialog
        title: qsTr("Choose download folder")
        onAccepted: {
            const path = selectedFolder.toString().replace(/^file:\/\//, "")
            directoryField.text = decodeURIComponent(path)
            backend.setDirectory(directoryField.text)
        }
    }
}
