// SPDX-FileCopyrightText: 2026 GXDE OS Team
// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.deepin.dtk 1.0 as D

FocusScope {
    id: root
    required property var manager
    required property var allocateId
    required property var dialogParent
    objectName: "memoryManagerPanel"
    anchors.fill: parent
    property var callbacks: ({})
    property var records: []
    property var workspaces: []
    property string workspace: ""
    property string errorText: ""
    property int pendingRequests: 0
    readonly property bool busy: pendingRequests > 0
    property int queryRevision: 0
    function request(args, done) {
        const id = allocateId()
        pendingRequests++
        errorText = ""
        callbacks[id] = (result, error) => {
            pendingRequests--
            if (error) errorText = error
            done(result, error)
        }
        manager.request(id, workspace, args)
    }
    function displayTime(value) {
        const date = new Date(String(value).replace(" ", "T") + "Z")
        return isNaN(date.getTime()) ? value : Qt.formatDateTime(date, Qt.DefaultLocaleShortDate)
    }
    function reload() {
        const revision = ++queryRevision
        request({action: query.text.trim() ? "search" : "dump", scope: workspace ? "project" : "global", keyword: query.text.trim()},
            (result, error) => { if (revision === queryRevision) records = error ? [] : (result.records || []) })
    }
    function edit(record) {
        const dialog = editorComponent.createObject(root, {record, transientParent: root.dialogParent})
        dialog.open()
    }
    function removeRecord(record) {
        request({action: "remove", scope: workspace ? "project" : "global", id: record.id},
            (result, error) => { if (!error) reload() })
    }
    function confirmDelete(record) {
        const dialog = deleteComponent.createObject(root, {record, transientParent: root.dialogParent})
        dialog.open()
    }
    function refresh() {
        request({action: "workspaces"}, (result, error) => {
            if (error) return
            workspaces = (result.workspaces || []).sort((a, b) => a.dir.localeCompare(b.dir))
            if (workspace && !workspaces.some(item => item.dir === workspace)) { workspace = ""; query.text = "" }
            reload()
        })
    }
    Component.onCompleted: refresh()
    Connections {
        target: root.manager
        function onReplied(id, result, error) {
            const callback = root.callbacks[id]
            if (!callback) return
            delete root.callbacks[id]
            callback(result, error)
        }
    }
    // Reuse the main content frame's background, like the Skills panel.
    MouseArea {
        anchors.fill: parent
        onPressed: root.forceActiveFocus()
        onWheel: wheel => { wheel.accepted = true }
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
        LayoutMirroring.childrenInherit: true
        spacing: 14
        D.Label { text: qsTr("记忆管理器"); font.pixelSize: 18; font.bold: true }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            enabled: !root.busy
            D.ComboBox {
                objectName: "memoryScope"
                currentIndex: root.workspace === "" ? 0 : root.workspaces.findIndex(item => item.dir === root.workspace) + 1
                Layout.fillWidth: true
                model: [qsTr("全局记忆"), ...root.workspaces.map(w => w.dir)]
                onActivated: index => {
                    root.workspace = index === 0 ? "" : root.workspaces[index - 1].dir
                    query.text = ""
                    root.reload()
                }
            }
            D.Button { text: qsTr("刷新"); onClicked: root.refresh() }
            D.Button { text: qsTr("新增记忆"); objectName: "addMemory"; onClicked: root.edit(null) }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            enabled: !root.busy
            D.TextField {
                id: query
                objectName: "memorySearch"
                Layout.fillWidth: true
                placeholderText: qsTr("搜索记忆")
                onAccepted: root.reload()
            }
            D.Button { text: qsTr("搜索"); onClicked: root.reload() }
        }
        D.Label {
            Layout.fillWidth: true
            text: root.errorText
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            visible: text !== ""
        }
        Item {
            objectName: "memoryListArea"
            Layout.fillWidth: true
            Layout.fillHeight: true
            ListView {
                id: list
                anchors.fill: parent
                clip: true
                spacing: 12
                model: root.records
                enabled: !root.busy
                D.ScrollBar.vertical: D.ScrollBar {}
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    width: list.width - 10
                    height: card.implicitHeight + 28
                    radius: 10
                    color: D.DTK.themeType === D.ApplicationHelper.DarkType ? "#16ffffff" : "#09000000"
                    ColumnLayout {
                        id: card
                        anchors {left: parent.left; right: parent.right; top: parent.top; margins: 14}
                        spacing: 10
                        D.Label {
                            Layout.fillWidth: true
                            text: row.modelData.content
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                            maximumLineCount: 5
                            elide: Text.ElideRight
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            D.Label {
                                Layout.fillWidth: true
                                text: "#" + row.modelData.id + " · " + row.modelData.created_by + " · " + root.displayTime(row.modelData.creation_time)
                                textFormat: Text.PlainText
                                opacity: 0.65
                                elide: Text.ElideMiddle
                            }
                            D.Button { text: qsTr("编辑"); onClicked: root.edit(row.modelData) }
                            D.Button {
                                text: qsTr("删除")
                                objectName: "deleteMemory-" + row.modelData.id
                                onClicked: root.confirmDelete(row.modelData)
                            }
                        }
                    }
                }
            }
            D.Label {
                anchors.centerIn: parent
                text: query.text.trim() ? qsTr("未找到匹配的记忆") : qsTr("暂无记忆")
                visible: !root.busy && root.records.length === 0 && root.errorText === ""
                opacity: 0.6
            }
            D.BusyIndicator { anchors.centerIn: parent; running: root.busy; visible: running }
        }
    }
    Component {
        id: editorComponent
        AiDialog {
            id: editor
            required property var record
            title: record ? qsTr("编辑记忆") : qsTr("新增记忆")
            frameWidth: Math.min(540, Screen.desktopAvailableWidth - 96)
            standardButtons: AiDialog.NoButton
            closeButtonVisible: !root.busy
            closeOnEscape: !root.busy
            property string failure: ""
            onOpened: {
                body.forceActiveFocus()
            }
            onClosed: destroy()
            ColumnLayout {
                LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
                LayoutMirroring.childrenInherit: true
                width: parent.width
                spacing: 12
                Flickable {
                    id: viewport
                    Layout.fillWidth: true
                    Layout.preferredHeight: 220
                    clip: true
                    contentWidth: width
                    contentHeight: body.height
                    D.ScrollBar.vertical: D.ScrollBar {}
                    D.TextArea {
                        id: body
                        objectName: "memoryContent"
                        width: viewport.width
                        height: Math.max(viewport.height, implicitHeight)
                        text: editor.record ? editor.record.content : ""
                        placeholderText: qsTr("输入记忆内容")
                        wrapMode: TextEdit.Wrap
                        selectByMouse: true
                        enabled: !root.busy
                        onCursorRectangleChanged: {
                            if (cursorRectangle.y < viewport.contentY)
                                viewport.contentY = cursorRectangle.y
                            else if (cursorRectangle.y + cursorRectangle.height > viewport.contentY + viewport.height)
                                viewport.contentY = cursorRectangle.y + cursorRectangle.height - viewport.height
                        }
                    }
                }
                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: 10
                    D.Button { text: qsTr("取消"); enabled: !root.busy; onClicked: editor.close() }
                    D.Button {
                        text: qsTr("保存")
                        objectName: "saveMemory"
                        highlighted: true
                        enabled: !root.busy && body.text.trim() !== ""
                        onClicked: {
                            const args = {action: editor.record ? "update" : "add", scope: root.workspace ? "project" : "global", content: body.text.trim()}
                            if (editor.record) args.id = editor.record.id
                            root.request(args, (result, error) => {
                                if (error || (editor.record && !result.updated)) {
                                    editor.failure = error || qsTr("记忆不存在，请刷新后重试。")
                                    return
                                }
                                editor.close()
                                root.reload()
                            })
                        }
                    }
                }
                D.Label {Layout.fillWidth: true; text: editor.failure; textFormat: Text.PlainText; wrapMode: Text.Wrap; visible: text !== ""}
            }
        }
    }
    Component {
        id: deleteComponent
        AiDialog {
            id: deletePrompt
            required property var record
            objectName: "memoryDeleteDialog"
            title: qsTr("删除这条记忆？")
            text: qsTr("删除后无法恢复。")
            frameWidth: 400
            standardButtons: AiDialog.Cancel | AiDialog.Discard
            closeButtonVisible: true
            onOpened: {
                deletePrompt.standardButton(AiDialog.Cancel).text = qsTr("取消")
                deletePrompt.standardButton(AiDialog.Discard).text = qsTr("删除")
                deletePrompt.standardButton(AiDialog.Discard).objectName = "confirmDeleteMemory"
            }
            onClicked: button => {
                if (button !== deletePrompt.standardButton(AiDialog.Discard)) return
                root.removeRecord(deletePrompt.record)
                deletePrompt.close()
            }
            onClosed: destroy()
        }
    }
}
