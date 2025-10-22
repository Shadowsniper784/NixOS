pragma ComponentBehavior: Bound

import "root:/widgets"
import "root:/services"
import "root:/utils"
import "root:/config"
import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    required property bool shouldUpdate
    required property PersistentProperties visibilities

    property var selectedContainer: Docker.containers.length > 0 ? Docker.containers[0] : null

    implicitWidth: containerList.implicitWidth + details.implicitWidth + details.anchors.leftMargin + stats.implicitWidth + stats.anchors.leftMargin + Appearance.padding.large * 3
    implicitHeight: 500

    Timer {
        running: root.shouldUpdate
        interval: 3000
        triggeredOnStart: true
        repeat: true
        onTriggered: Docker.refresh()
    }

    Connections {
        target: Docker
        
        function onContainersChanged(): void {
            // Update selected container reference if it still exists
            if (root.selectedContainer) {
                const found = Docker.containers.find(c => c.id === root.selectedContainer.id);
                if (found) {
                    root.selectedContainer = found;
                } else if (Docker.containers.length > 0) {
                    root.selectedContainer = Docker.containers[0];
                } else {
                    root.selectedContainer = null;
                }
            } else if (Docker.containers.length > 0) {
                root.selectedContainer = Docker.containers[0];
            }
        }
    }

    // Container List
    StyledRect {
        id: containerList

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: Appearance.padding.large

        implicitWidth: 300
        implicitHeight: 500

        color: Colours.palette.m3surfaceContainerHigh
        radius: Appearance.rounding.normal

        Column {
            anchors.fill: parent
            anchors.margins: Appearance.padding.normal

            spacing: Appearance.spacing.small

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Appearance.spacing.small

                StyledText {
                    id: headerText

                    anchors.verticalCenter: parent.verticalCenter

                    text: qsTr("Docker Containers")
                    color: Colours.palette.m3primary
                    font.pointSize: Appearance.font.size.large
                    font.weight: Font.Medium
                }

                StyledRect {
                    anchors.verticalCenter: parent.verticalCenter

                    implicitWidth: countText.implicitWidth + Appearance.padding.small * 2
                    implicitHeight: countText.implicitHeight + Appearance.padding.smaller * 2

                    color: Colours.palette.m3primaryContainer
                    radius: Appearance.rounding.full

                    StyledText {
                        id: countText

                        anchors.centerIn: parent

                        text: Docker.containers.length.toString()
                        color: Colours.palette.m3onPrimaryContainer
                        font.pointSize: Appearance.font.size.small
                        font.weight: Font.Bold
                    }
                }
            }

            Rectangle {
                id: separator

                width: parent.width
                height: 1
                color: Colours.palette.m3outlineVariant
            }

            ScrollView {
                width: parent.width
                height: parent.height - parent.spacing * 2 - headerText.implicitHeight - separator.implicitHeight

                clip: true

                Column {
                    width: parent.width
                    spacing: Appearance.spacing.small

                    StyledText {
                        visible: Docker.containers.length === 0
                        width: parent.width

                        text: qsTr("No containers found")
                        color: Colours.palette.m3onSurfaceVariant
                        font.pointSize: Appearance.font.size.normal
                        horizontalAlignment: Text.AlignHCenter
                        topPadding: Appearance.padding.large
                    }

                    Repeater {
                        model: Docker.containers

                        StyledRect {
                            id: containerItem

                            required property var modelData

                            width: parent.width
                            implicitHeight: containerContent.implicitHeight + Appearance.padding.normal * 2

                            color: root.selectedContainer?.id === containerItem.modelData.id ? Colours.palette.m3primaryContainer : Colours.palette.m3surfaceContainer
                            radius: Appearance.rounding.small

                            StateLayer {
                                radius: parent.radius
                                color: Colours.palette.m3onSurface

                                function onClicked(): void {
                                    root.selectedContainer = containerItem.modelData;
                                }
                            }

                            Column {
                                id: containerContent

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.margins: Appearance.padding.normal

                                spacing: Appearance.spacing.smaller

                                Row {
                                    width: parent.width
                                    spacing: Appearance.spacing.small

                                    MaterialIcon {
                                        id: statusIcon

                                        anchors.verticalCenter: parent.verticalCenter

                                        text: containerItem.modelData.state === "running" ? "check_circle" : 
                                              containerItem.modelData.state === "paused" ? "pause_circle" :
                                              containerItem.modelData.state === "exited" ? "cancel" :
                                              "help"
                                        color: containerItem.modelData.state === "running" ? Colours.palette.m3tertiary : 
                                               containerItem.modelData.state === "paused" ? Colours.palette.m3secondary : 
                                               Colours.palette.m3error
                                        font.pointSize: Appearance.font.size.normal
                                        fill: 1
                                    }

                                    StyledText {
                                        width: parent.width - statusIcon.implicitWidth - parent.spacing
                                        
                                        text: containerItem.modelData.name
                                        color: root.selectedContainer?.id === containerItem.modelData.id ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSurface
                                        font.pointSize: Appearance.font.size.normal
                                        font.weight: Font.Medium
                                        elide: Text.ElideRight
                                    }
                                }

                                StyledText {
                                    width: parent.width
                                    
                                    text: containerItem.modelData.image
                                    color: root.selectedContainer?.id === containerItem.modelData.id ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSurfaceVariant
                                    font.pointSize: Appearance.font.size.small
                                    elide: Text.ElideMiddle
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Container Details
    Column {
        id: details

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: containerList.right
        anchors.leftMargin: Appearance.spacing.large

        spacing: Appearance.spacing.normal
        visible: root.selectedContainer !== null

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter

            text: root.selectedContainer?.name ?? qsTr("No container selected")
            color: Colours.palette.m3primary
            font.pointSize: Appearance.font.size.extraLarge
            font.weight: Font.Medium
        }

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter

            text: root.selectedContainer?.image ?? ""
            color: Colours.palette.m3secondary
            font.pointSize: Appearance.font.size.normal
        }

        StyledRect {
            anchors.horizontalCenter: parent.horizontalCenter

            implicitWidth: statusText.implicitWidth + Appearance.padding.normal * 2
            implicitHeight: statusText.implicitHeight + Appearance.padding.small * 2

            color: root.selectedContainer?.state === "running" ? Colours.palette.m3tertiaryContainer : 
                   root.selectedContainer?.state === "paused" ? Colours.palette.m3secondaryContainer : 
                   Colours.palette.m3errorContainer
            radius: Appearance.rounding.full

            StyledText {
                id: statusText

                anchors.centerIn: parent

                text: root.selectedContainer?.state?.toUpperCase() ?? "N/A"
                color: root.selectedContainer?.state === "running" ? Colours.palette.m3onTertiaryContainer : 
                       root.selectedContainer?.state === "paused" ? Colours.palette.m3onSecondaryContainer : 
                       Colours.palette.m3onErrorContainer
                font.pointSize: Appearance.font.size.small
                font.weight: Font.Medium
            }
        }

        Grid {
            anchors.horizontalCenter: parent.horizontalCenter

            columns: 2
            columnSpacing: Appearance.spacing.normal
            rowSpacing: Appearance.spacing.small

            StyledText {
                text: qsTr("ID:")
                color: Colours.palette.m3outline
                font.pointSize: Appearance.font.size.small
            }

            StyledText {
                text: root.selectedContainer?.id?.substring(0, 12) ?? "N/A"
                color: Colours.palette.m3onSurface
                font.pointSize: Appearance.font.size.small
                font.family: "monospace"
            }

            StyledText {
                text: qsTr("Age:")
                color: Colours.palette.m3outline
                font.pointSize: Appearance.font.size.small
            }

            StyledText {
                text: root.selectedContainer?.uptimeDuration ?? "N/A"
                color: Colours.palette.m3onSurface
                font.pointSize: Appearance.font.size.small
            }

            StyledText {
                text: qsTr("Ports:")
                color: Colours.palette.m3outline
                font.pointSize: Appearance.font.size.small
            }

            ColumnLayout { // Use ColumnLayout for proper spacing within the Grid cell
                id: portsDisplayColumn
                Layout.minimumWidth: 200 // Ensure it takes up enough space, adjust as needed
                spacing: 5 // Small spacing between port lines

                // If no ports, display "N/A"
                StyledText {
                    visible: !root.selectedContainer?.ports || root.selectedContainer.ports.length === 0
                    text: qsTr("N/A")
                    color: Colours.palette.m3onSurface
                    font.pointSize: Appearance.font.size.small
                }

                // If there are ports, use a Repeater
                Repeater {
                    model: root.selectedContainer?.ports ?? [] // Provide an empty array if null
                    delegate: StyledText {
                        required property var modelData
                        // Formatting logic similar to formatContainerPorts, but per delegate
                        property var port: modelData// Access the current port object

                        text: {
                            let hostMapping = "";
                            if (port.hostPort > 0) {
                                const hostIpDisplay = port.isIPv6 ? `[${port.hostIP}]` : port.hostIP;
                                hostMapping = `${hostIpDisplay}:${port.hostPort}->`;
                            }
                            return `${hostMapping}${port.containerPort}/${port.protocol}`;
                        }
                        color: Colours.palette.m3onSurface
                        font.pointSize: Appearance.font.size.small
                        // Eliding per line might still be useful if individual port strings are very long
                        elide: Text.ElideRight
                        width: portsDisplayColumn.width // Constrain width to the parent column's width
                    }
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter

            spacing: Appearance.spacing.small

            Control {
                icon: root.selectedContainer && root.selectedContainer.state === "running" ? "stop" : "play_arrow"
                canUse: root.selectedContainer
                primary: true

                function onClicked(): void {
                    if(!root.selectedContainer) return;
                    if (root.selectedContainer.state === "running") {
                        Docker.stopContainer(root.selectedContainer.id);
                    } else if (root.selectedContainer.state === "paused") {
                        Docker.unpauseContainer(root.selectedContainer.id);
                    } else {
                        Docker.startContainer(root.selectedContainer.id);
                    }
                }
            }


            Control {
                icon: "restart_alt"
                canUse: root.selectedContainer !== null
                primary: true

                function onClicked(): void {
                    Docker.restartContainer(root.selectedContainer.id);
                }
            }



            Control {
                icon: root.selectedContainer && root.selectedContainer.state === "paused" ? "play_pause" : "pause"
                canUse: root.selectedContainer

                function onClicked(): void {
                    if(!root.selectedContainer) return;
                    if (root.selectedContainer.state === "paused") {
                        Docker.unpauseContainer(root.selectedContainer.id);
                    } else {
                        Docker.pauseContainer(root.selectedContainer.id);
                    }
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter

            spacing: Appearance.spacing.small

            Control {
                icon: "terminal"
                canUse: root.selectedContainer && root.selectedContainer.state === "running"
                fill: false
                fontSize: Appearance.font.size.larger
                padding: Appearance.padding.small
                color: Colours.palette.m3surfaceContainer

                function onClicked(): void {
                    Docker.execShell(root.selectedContainer.id);
                }
            }

            Control {
                icon: "description"
                canUse: root.selectedContainer !== null
                fill: false
                fontSize: Appearance.font.size.larger
                padding: Appearance.padding.small
                color: Colours.palette.m3surfaceContainer

                function onClicked(): void {
                    Docker.viewLogs(root.selectedContainer.id);
                }
            }

            Control {
                icon: "delete_forever"
                canUse: root.selectedContainer && root.selectedContainer.state !== "running"
                fill: false
                fontSize: Appearance.font.size.larger
                padding: Appearance.padding.small
                color: Colours.palette.m3errorContainer
                iconColor: Colours.palette.m3onErrorContainer

                function onClicked(): void {
                    Docker.removeContainer(root.selectedContainer.id);
                }
            }
        }
    }

    // Stats Panel
    StyledRect {
        id: stats

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: details.right
        anchors.leftMargin: Appearance.spacing.large

        implicitWidth: 300
        implicitHeight: 500
        visible: root.selectedContainer !== null

        color: Colours.palette.m3surfaceContainerHigh
        radius: Appearance.rounding.normal

        Column {
            anchors.fill: parent
            anchors.margins: Appearance.padding.normal

            spacing: Appearance.spacing.normal

            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter

                text: qsTr("Container Stats")
                color: Colours.palette.m3primary
                font.pointSize: Appearance.font.size.large
                font.weight: Font.Medium
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Colours.palette.m3outlineVariant
            }

            StatItem {
                width: parent.width
                label: qsTr("CPU Usage")
                value: root.selectedContainer?.stats?.cpu ?? "0%"
                icon: "memory"
                progress: parseFloat(root.selectedContainer?.stats?.cpu) / 100 || 0
            }

            StatItem {
                width: parent.width
                label: qsTr("Memory")
                value: root.selectedContainer?.stats?.memory ?? "0 MB"
                icon: "storage"
                progress: (root.selectedContainer?.stats?.memoryPercent ?? 0) / 100
            }

            StatItem {
                width: parent.width
                label: qsTr("Network RX / TX")
                value: `${root.selectedContainer?.stats?.networkRx ?? "0B"} / ${root.selectedContainer?.stats?.networkTx ?? "0B"}`
                icon: "network_check"
                showProgress: false
            }

            StatItem {
                width: parent.width
                label: qsTr("Block I/O")
                value: `${root.selectedContainer?.stats?.blockRead ?? "0B"} / ${root.selectedContainer?.stats?.blockWrite ?? "0B"}`
                icon: "save"
                showProgress: false
            }

            StatItem {
                width: parent.width
                label: qsTr("PIDs")
                value: root.selectedContainer?.stats?.pids ?? "0"
                icon: "format_list_numbered"
                showProgress: false
            }
        }
    }

    component Control: StyledRect {
        id: control

        required property string icon
        required property bool canUse
        property int fontSize: Appearance.font.size.extraLarge
        property int padding: Appearance.padding.normal
        property bool fill: true
        property bool primary: false
        property color iconColor: canUse ? primary ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface : Colours.palette.m3outline
        
        function onClicked(): void {}

        implicitWidth: Math.max(iconItem.implicitWidth, iconItem.implicitHeight) + padding * 2
        implicitHeight: implicitWidth

        radius: Appearance.rounding.full
        color: primary && canUse ? Colours.palette.m3primary : "transparent"

        StateLayer {
            disabled: !control.canUse
            radius: parent.radius
            color: control.primary ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface

            function onClicked(): void {
                control.onClicked();
            }
        }

        MaterialIcon {
            id: iconItem

            anchors.centerIn: parent
            anchors.verticalCenterOffset: font.pointSize * 0.05

            fill: control.fill ? 1 : 0
            text: control.icon
            color: control.iconColor
            font.pointSize: control.fontSize
        }
    }

    component StatItem: Column {
        id: statItem

        required property string label
        required property string value
        required property string icon
        property real progress: 0
        property bool showProgress: true

        spacing: Appearance.spacing.small

        Row {
            width: parent.width
            spacing: Appearance.spacing.small

            MaterialIcon {
                id: iconItem

                anchors.verticalCenter: parent.verticalCenter

                text: statItem.icon
                color: Colours.palette.m3primary
                font.pointSize: Appearance.font.size.normal
            }

            StyledText {
                width: parent.width - iconItem.implicitWidth - parent.spacing

                text: statItem.label
                color: Colours.palette.m3onSurface
                font.pointSize: Appearance.font.size.normal
                font.weight: Font.Medium
            }
        }

        StyledText {
            anchors.right: parent.right

            text: statItem.value
            color: Colours.palette.m3secondary
            font.pointSize: Appearance.font.size.small
            font.family: "monospace"
        }

        StyledRect {
            width: parent.width
            implicitHeight: 6
            visible: statItem.showProgress

            color: Colours.palette.m3surfaceContainer
            radius: Appearance.rounding.full

            StyledRect {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom

                width: parent.width * Math.min(1, statItem.progress)

                color: statItem.progress > 0.8 ? Colours.palette.m3error : 
                       statItem.progress > 0.6 ? Colours.palette.m3tertiary : 
                       Colours.palette.m3primary
                radius: parent.radius

                Behavior on width {
                    NumberAnimation {
                        duration: Appearance.anim.durations.normal
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on color {
                    ColorAnimation {
                        duration: Appearance.anim.durations.normal
                    }
                }
            }
        }
    }
}