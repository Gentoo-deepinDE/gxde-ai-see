// SPDX-FileCopyrightText: 2026 GXDE OS Team
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import org.deepin.dtk 1.0 as D

/*
 * DTK replacement for GXTK's GXDialog: a message, custom content and a
 * right-aligned row of standard buttons.  It keeps the accept()/reject()/
 * standardButton() interface the AI See dialogs use.
 */
AiAbstractDialog {
    id: control

    enum Button {
        NoButton = 0,
        Ok = 1,
        Save = 2,
        Cancel = 4,
        Discard = 8
    }
    enum Result {
        Rejected = 0,
        Accepted = 1
    }

    default property alias dialogContent: column.data

    property string text
    property int standardButtons: 0
    property bool closeButtonVisible: true
    property int result: AiDialog.Rejected

    signal accepted()
    signal rejected()
    signal clicked(var button)

    autoHeight: true
    contentHeight: contentLayout.implicitHeight + 36
    onOpened: priv.finished = false
    onClosed: {
        if (!priv.finished) {
            priv.finished = true
            result = AiDialog.Rejected
            rejected()
        }
    }

    QtObject {
        id: priv
        property bool finished: true
    }

    function accept() {
        done(AiDialog.Accepted)
    }

    function reject() {
        done(AiDialog.Rejected)
    }

    function done(value) {
        if (priv.finished)
            return
        priv.finished = true
        result = value
        if (value === AiDialog.Accepted)
            accepted()
        else
            rejected()
        close()
    }

    function buttonKind(button) {
        // Accept both our compact flags and Qt's DialogButtonBox flags used by
        // the native tests and any Qt Quick Dialogs compatibility callers.
        if (button === AiDialog.Ok || button === 0x400)
            return AiDialog.Ok
        if (button === AiDialog.Save || button === 0x800)
            return AiDialog.Save
        if (button === AiDialog.Cancel || button === 0x400000)
            return AiDialog.Cancel
        if (button === AiDialog.Discard || button === 0x800000)
            return AiDialog.Discard
        return AiDialog.NoButton
    }

    function standardButton(button) {
        const kind = buttonKind(button)
        if (kind === AiDialog.Ok)
            return okButton
        if (kind === AiDialog.Save)
            return saveButton
        if (kind === AiDialog.Cancel)
            return cancelButton
        if (kind === AiDialog.Discard)
            return discardButton
        return null
    }

    function pressButton(button) {
        const kind = buttonKind(button)
        clicked(standardButton(kind))
        if (priv.finished || !visible)
            return
        if (kind === AiDialog.Ok || kind === AiDialog.Save)
            accept()
        else
            reject()
    }

    Item {
        anchors.fill: parent

        ColumnLayout {
            id: contentLayout
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            anchors.topMargin: 16
            spacing: 10

            D.Label {
                Layout.fillWidth: true
                visible: control.text !== ""
                text: control.text
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
            }

            Column {
                id: column
                Layout.fillWidth: true
                spacing: 8
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                visible: control.standardButtons !== 0

                Item { Layout.fillWidth: true }

                D.Button {
                    id: cancelButton
                    text: qsTr("取消")
                    visible: (control.standardButtons & AiDialog.Cancel) !== 0
                    onClicked: control.pressButton(AiDialog.Cancel)
                }
                D.Button {
                    id: discardButton
                    text: qsTr("删除")
                    visible: (control.standardButtons & AiDialog.Discard) !== 0
                    onClicked: control.pressButton(AiDialog.Discard)
                }
                D.Button {
                    id: saveButton
                    text: qsTr("保存")
                    highlighted: true
                    visible: (control.standardButtons & AiDialog.Save) !== 0
                    onClicked: control.pressButton(AiDialog.Save)
                }
                D.Button {
                    id: okButton
                    text: qsTr("确定")
                    highlighted: true
                    visible: (control.standardButtons & AiDialog.Ok) !== 0
                    onClicked: control.pressButton(AiDialog.Ok)
                }
            }
        }
    }
}
