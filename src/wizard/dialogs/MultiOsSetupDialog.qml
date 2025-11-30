// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2025 Raspberry Pi Ltd
// r.piflasher Blue Edition - Multi-OS Setup Dialog

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import RpiImager
import "../../qmlcomponents"

BaseDialog {
    id: root
    
    // Override positioning for overlayParent support
    required property Item overlayParent
    parent: overlayParent
    anchors.centerIn: parent

    // Storage device information
    property string driveName: ""
    property string device: ""
    property real totalSizeGB: 0.0
    
    // Multi-OS configuration state
    property bool multiOsEnabled: false
    property string partitionMode: ""  // "auto" or "manual"
    property int osCount: 2  // Number of OSes for auto-partition mode
    property var manualPartitions: []  // Array of partition sizes for manual mode
    
    // Dialog state management
    property int currentScreen: 0  // 0: initial choice, 1: partition config
    
    signal confirmed()
    signal cancelled()

    // Custom escape handling
    function escapePressed() {
        root.close()
        root.cancelled()
    }

    // Reset dialog state when opened
    onOpened: {
        currentScreen = 0
        multiOsEnabled = false
        partitionMode = ""
        osCount = 2
        manualPartitions = []
        osCountInput.text = "2"
        
        // Set focus to first option
        Qt.callLater(function() {
            yesButton.forceActiveFocus()
        })
    }
    
    // Register focus groups when component is ready
    Component.onCompleted: {
        registerFocusGroup("initial_choice", function(){ 
            return currentScreen === 0 ? [yesButton, noButton] : []
        }, 0)
        registerFocusGroup("partition_mode", function(){ 
            return currentScreen === 1 ? [autoPartitionButton, manualPartitionButton] : []
        }, 1)
        registerFocusGroup("auto_config", function(){
            return currentScreen === 1 && partitionMode === "auto" ? [osCountInput, confirmAutoButton, backToModeButton] : []
        }, 2)
        registerFocusGroup("manual_config", function(){
            return currentScreen === 1 && partitionMode === "manual" ? [manualPartitionsColumn, confirmManualButton, backToModeButton] : []
        }, 3)
    }

    // Main content stack
    StackLayout {
        Layout.fillWidth: true
        currentIndex: root.currentScreen
        
        // Screen 0: Initial multi-OS choice
        ColumnLayout {
            spacing: Style.spacingMedium
            
            Text {
                text: qsTr("Multi-OS Setup")
                font.pixelSize: Style.fontSizeHeading
                font.family: Style.fontFamilyBold
                font.bold: true
                color: Style.formLabelColor
                Layout.fillWidth: true
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
            
            Text {
                text: qsTr("Do you want to install multiple operating systems on this drive?")
                font.pixelSize: Style.fontSizeDescription
                font.family: Style.fontFamily
                color: Style.textDescriptionColor
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
            
            // Drive info
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: driveInfoLayout.implicitHeight + Style.spacingMedium * 2
                color: Style.listViewRowBackgroundColor
                radius: Style.cardRadius
                border.color: Style.titleSeparatorColor
                border.width: 1
                
                ColumnLayout {
                    id: driveInfoLayout
                    anchors.fill: parent
                    anchors.margins: Style.spacingMedium
                    spacing: Style.spacingXXSmall
                    
                    Text {
                        text: root.driveName
                        font.pixelSize: Style.fontSizeFormLabel
                        font.family: Style.fontFamilyBold
                        font.bold: true
                        color: Style.formLabelColor
                        Layout.fillWidth: true
                    }
                    
                    Text {
                        text: qsTr("Total capacity: %1 GB").arg(root.totalSizeGB.toFixed(2))
                        font.pixelSize: Style.fontSizeDescription
                        font.family: Style.fontFamily
                        color: Style.textDescriptionColor
                        Layout.fillWidth: true
                    }
                }
            }
            
            Rectangle { implicitHeight: 1; Layout.fillWidth: true; color: Style.titleSeparatorColor }
            
            // Option buttons
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Style.spacingSmall
                
                ImButton {
                    id: yesButton
                    Layout.fillWidth: true
                    text: qsTr("Yes - Set up multiple operating systems")
                    activeFocusOnTab: true
                    onClicked: {
                        root.multiOsEnabled = true
                        root.currentScreen = 1
                        Qt.callLater(function() {
                            autoPartitionButton.forceActiveFocus()
                        })
                    }
                    Keys.onReturnPressed: clicked()
                    Keys.onEnterPressed: clicked()
                }
                
                ImButton {
                    id: noButton
                    Layout.fillWidth: true
                    text: qsTr("No - Install a single operating system")
                    activeFocusOnTab: true
                    onClicked: {
                        root.multiOsEnabled = false
                        root.close()
                        root.confirmed()
                    }
                    Keys.onReturnPressed: clicked()
                    Keys.onEnterPressed: clicked()
                }
            }
            
            Rectangle { implicitHeight: 1; Layout.fillWidth: true; color: Style.titleSeparatorColor }
            
            ImButtonRed {
                Layout.alignment: Qt.AlignRight
                text: qsTr("CANCEL")
                onClicked: {
                    root.close()
                    root.cancelled()
                }
            }
        }
        
        // Screen 1: Partition configuration mode selection
        ColumnLayout {
            spacing: Style.spacingMedium
            
            Text {
                text: qsTr("Configure Partitions")
                font.pixelSize: Style.fontSizeHeading
                font.family: Style.fontFamilyBold
                font.bold: true
                color: Style.formLabelColor
                Layout.fillWidth: true
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
            
            Text {
                text: qsTr("How do you want to configure partitions for multiple OS installations?")
                font.pixelSize: Style.fontSizeDescription
                font.family: Style.fontFamily
                color: Style.textDescriptionColor
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
            
            Rectangle { implicitHeight: 1; Layout.fillWidth: true; color: Style.titleSeparatorColor }
            
            // Partition mode selection (only show if no mode selected yet)
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Style.spacingSmall
                visible: root.partitionMode === ""
                
                ImButton {
                    id: autoPartitionButton
                    Layout.fillWidth: true
                    text: qsTr("Auto-partition: Divide storage equally")
                    activeFocusOnTab: true
                    onClicked: {
                        root.partitionMode = "auto"
                        Qt.callLater(function() {
                            osCountInput.forceActiveFocus()
                        })
                    }
                }
                
                ImButton {
                    id: manualPartitionButton
                    Layout.fillWidth: true
                    text: qsTr("Manual partitioning: Set partition sizes myself")
                    activeFocusOnTab: true
                    onClicked: {
                        root.partitionMode = "manual"
                        initializeManualPartitions()
                    }
                }
            }
            
            // Auto-partition configuration
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Style.spacingMedium
                visible: root.partitionMode === "auto"
                
                Text {
                    text: qsTr("How many operating systems do you want to install?")
                    font.pixelSize: Style.fontSizeDescription
                    font.family: Style.fontFamily
                    color: Style.textDescriptionColor
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
                
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Style.spacingMedium
                    
                    Text {
                        text: qsTr("Number of OSes:")
                        font.pixelSize: Style.fontSizeFormLabel
                        font.family: Style.fontFamily
                        color: Style.formLabelColor
                    }
                    
                    ImTextField {
                        id: osCountInput
                        Layout.preferredWidth: 100
                        text: "2"
                        validator: IntValidator { bottom: 2; top: 10 }
                        onTextChanged: {
                            var count = parseInt(text)
                            if (!isNaN(count) && count >= 2 && count <= 10) {
                                root.osCount = count
                            }
                        }
                    }
                    
                    Item { Layout.fillWidth: true }
                }
                
                // Show partition preview
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: autoPreviewLayout.implicitHeight + Style.spacingMedium * 2
                    color: Style.listViewRowBackgroundColor
                    radius: Style.cardRadius
                    border.color: Style.titleSeparatorColor
                    border.width: 1
                    
                    ColumnLayout {
                        id: autoPreviewLayout
                        anchors.fill: parent
                        anchors.margins: Style.spacingMedium
                        spacing: Style.spacingXSmall
                        
                        Text {
                            text: qsTr("Partition Preview:")
                            font.pixelSize: Style.fontSizeFormLabel
                            font.family: Style.fontFamilyBold
                            font.bold: true
                            color: Style.formLabelColor
                        }
                        
                        Text {
                            text: qsTr("• Boot Manager: %1 GB (reserved)").arg(getBootManagerSize().toFixed(2))
                            font.pixelSize: Style.fontSizeDescription
                            font.family: Style.fontFamily
                            color: Style.textDescriptionColor
                        }
                        
                        Repeater {
                            model: root.osCount
                            Text {
                                required property int index
                                text: qsTr("• OS %1: %2 GB").arg(index + 1).arg(getAutoPartitionSize().toFixed(2))
                                font.pixelSize: Style.fontSizeDescription
                                font.family: Style.fontFamily
                                color: Style.textDescriptionColor
                            }
                        }
                    }
                }
                
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Style.spacingMedium
                    
                    ImButton {
                        id: backToModeButton
                        text: qsTr("← Back")
                        onClicked: {
                            root.partitionMode = ""
                            Qt.callLater(function() {
                                autoPartitionButton.forceActiveFocus()
                            })
                        }
                    }
                    
                    Item { Layout.fillWidth: true }
                    
                    ImButton {
                        id: confirmAutoButton
                        text: qsTr("Confirm Auto-Partition")
                        onClicked: {
                            root.close()
                            root.confirmed()
                        }
                    }
                }
            }
            
            // Manual partition configuration
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Style.spacingMedium
                visible: root.partitionMode === "manual"
                
                Text {
                    text: qsTr("Configure partition sizes manually. The first partition will be reserved for the Boot Manager.")
                    font.pixelSize: Style.fontSizeDescription
                    font.family: Style.fontFamily
                    color: Style.textDescriptionColor
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
                
                ScrollView {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(300, manualPartitionsColumn.implicitHeight)
                    clip: true
                    
                    ColumnLayout {
                        id: manualPartitionsColumn
                        width: parent.width
                        spacing: Style.spacingSmall
                        
                        // Boot Manager partition (fixed)
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: bootMgrLayout.implicitHeight + Style.spacingSmall * 2
                            color: Style.listViewRowBackgroundColor
                            radius: Style.cardRadius
                            border.color: Style.accentColor
                            border.width: 2
                            
                            RowLayout {
                                id: bootMgrLayout
                                anchors.fill: parent
                                anchors.margins: Style.spacingSmall
                                spacing: Style.spacingMedium
                                
                                Text {
                                    text: qsTr("Boot Manager:")
                                    font.pixelSize: Style.fontSizeFormLabel
                                    font.family: Style.fontFamilyBold
                                    font.bold: true
                                    color: Style.formLabelColor
                                    Layout.preferredWidth: 150
                                }
                                
                                Text {
                                    text: qsTr("%1 GB (reserved)").arg(getBootManagerSize().toFixed(2))
                                    font.pixelSize: Style.fontSizeDescription
                                    font.family: Style.fontFamily
                                    color: Style.textDescriptionColor
                                }
                                
                                Item { Layout.fillWidth: true }
                            }
                        }
                        
                        // Manual OS partitions
                        Repeater {
                            model: root.manualPartitions
                            
                            Rectangle {
                                required property int index
                                required property var modelData
                                Layout.fillWidth: true
                                implicitHeight: partLayout.implicitHeight + Style.spacingSmall * 2
                                color: Style.listViewRowBackgroundColor
                                radius: Style.cardRadius
                                border.color: Style.titleSeparatorColor
                                border.width: 1
                                
                                RowLayout {
                                    id: partLayout
                                    anchors.fill: parent
                                    anchors.margins: Style.spacingSmall
                                    spacing: Style.spacingMedium
                                    
                                    Text {
                                        text: qsTr("OS %1:").arg(index + 1)
                                        font.pixelSize: Style.fontSizeFormLabel
                                        font.family: Style.fontFamily
                                        color: Style.formLabelColor
                                        Layout.preferredWidth: 150
                                    }
                                    
                                    ImTextField {
                                        id: sizeField
                                        Layout.preferredWidth: 100
                                        text: modelData.size.toString()
                                        validator: DoubleValidator { bottom: 1.0; top: root.totalSizeGB }
                                        onTextChanged: {
                                            var newSize = parseFloat(text)
                                            if (!isNaN(newSize) && newSize >= 1.0) {
                                                var partitions = root.manualPartitions.slice()
                                                partitions[index].size = newSize
                                                root.manualPartitions = partitions
                                            }
                                        }
                                    }
                                    
                                    Text {
                                        text: qsTr("GB")
                                        font.pixelSize: Style.fontSizeDescription
                                        font.family: Style.fontFamily
                                        color: Style.textDescriptionColor
                                    }
                                    
                                    Item { Layout.fillWidth: true }
                                    
                                    ImButtonRed {
                                        text: qsTr("Remove")
                                        visible: root.manualPartitions.length > 2
                                        onClicked: {
                                            var partitions = root.manualPartitions.slice()
                                            partitions.splice(index, 1)
                                            root.manualPartitions = partitions
                                        }
                                    }
                                }
                            }
                        }
                        
                        ImButton {
                            Layout.fillWidth: true
                            text: qsTr("+ Add OS Partition")
                            visible: root.manualPartitions.length < 10
                            onClicked: {
                                var partitions = root.manualPartitions.slice()
                                partitions.push({ size: 10.0 })
                                root.manualPartitions = partitions
                            }
                        }
                    }
                }
                
                // Validation message
                Text {
                    id: validationMessage
                    Layout.fillWidth: true
                    text: getValidationMessage()
                    font.pixelSize: Style.fontSizeDescription
                    font.family: Style.fontFamily
                    color: isManualConfigValid() ? Style.textDescriptionColor : Style.formLabelErrorColor
                    wrapMode: Text.WordWrap
                    visible: text.length > 0
                }
                
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Style.spacingMedium
                    
                    ImButton {
                        text: qsTr("← Back")
                        onClicked: {
                            root.partitionMode = ""
                            Qt.callLater(function() {
                                autoPartitionButton.forceActiveFocus()
                            })
                        }
                    }
                    
                    Item { Layout.fillWidth: true }
                    
                    ImButton {
                        id: confirmManualButton
                        text: qsTr("Confirm Manual Partitions")
                        enabled: isManualConfigValid()
                        onClicked: {
                            root.close()
                            root.confirmed()
                        }
                    }
                }
            }
            
            // Cancel button (only show when no mode selected)
            Rectangle { 
                implicitHeight: 1
                Layout.fillWidth: true
                color: Style.titleSeparatorColor
                visible: root.partitionMode === ""
            }
            
            ImButtonRed {
                Layout.alignment: Qt.AlignRight
                text: qsTr("CANCEL")
                visible: root.partitionMode === ""
                onClicked: {
                    root.close()
                    root.cancelled()
                }
            }
        }
    }
    
    // Helper functions
    function getBootManagerSize() {
        // Reserve 2 GB for boot manager
        return 2.0
    }
    
    function getAutoPartitionSize() {
        // Calculate remaining space after boot manager, divided equally
        var remaining = root.totalSizeGB - getBootManagerSize()
        return remaining / root.osCount
    }
    
    function initializeManualPartitions() {
        // Start with 2 OS partitions
        root.manualPartitions = [
            { size: 10.0 },
            { size: 10.0 }
        ]
    }
    
    function getTotalManualSize() {
        var total = getBootManagerSize()
        for (var i = 0; i < root.manualPartitions.length; i++) {
            total += root.manualPartitions[i].size
        }
        return total
    }
    
    function isManualConfigValid() {
        if (root.manualPartitions.length < 2) return false
        
        var total = getTotalManualSize()
        return total <= root.totalSizeGB
    }
    
    function getValidationMessage() {
        if (root.manualPartitions.length === 0) {
            return qsTr("Add at least 2 OS partitions")
        }
        
        var total = getTotalManualSize()
        var available = root.totalSizeGB
        
        if (total > available) {
            return qsTr("Total size (%1 GB) exceeds available space (%2 GB). Please reduce partition sizes.").arg(total.toFixed(2)).arg(available.toFixed(2))
        }
        
        var remaining = available - total
        if (remaining > 0.1) {
            return qsTr("Total allocated: %1 GB. Remaining: %2 GB").arg(total.toFixed(2)).arg(remaining.toFixed(2))
        }
        
        return ""
    }
}
