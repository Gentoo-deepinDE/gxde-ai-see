// SPDX-FileCopyrightText: 2026 GXDE OS Team
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Window
import org.deepin.dtk 1.0 as D

/*
 * DTK dialog window used as the base for AI See dialogs.
 *
 * Replaces GXTK's GXAbstractDialog with a D.DialogWindow so the dialogs get
 * DTK's native title bar, close button, rounded frame and background blur.
 * The content area is exposed as frameData, and frameWidth/frameHeight keep
 * the same meaning as before (without a separate shadow margin).
 */
D.DialogWindow {
    id: control

    default property alias frameData: body.data

    property int frameWidth: 380
    property int frameHeight: 200
    property bool autoHeight: false
    property bool closeOnEscape: true
    property bool movable: true
    /* Used when autoHeight is true; derived dialogs compute this from their layout. */
    property real contentHeight: 0

    readonly property int chromeHeight: 50 + (title !== "" ? titleMetrics.height : 0)

    signal opened()
    signal closed()

    leftPadding: 0
    rightPadding: 0
    topPadding: 0
    width: frameWidth
    height: autoHeight ? chromeHeight + contentHeight + 2 : frameHeight
    minimumWidth: width
    maximumWidth: width
    minimumHeight: height
    maximumHeight: height
    modality: Qt.WindowModal
    // D.DialogWindow makes the window transparent when behind-window blur is
    // enabled.  The blur path is not available everywhere (for example on
    // Treeland with portal blur disabled), which left the whole dialog see
    // through to the window underneath.  Keep an opaque dialog background.
    enableBehindWindowBlur: false

    function open() {
        if (transientParent && !visible) {
            x = transientParent.x + Math.round((transientParent.width - width) / 2)
            y = transientParent.y + Math.round((transientParent.height - height) / 2)
        }
        show()
        raise()
        requestActivate()
    }

    Item {
        id: body
        objectName: "dialogBody"
        width: parent ? parent.width : control.frameWidth
        height: control.autoHeight ? control.contentHeight : (parent ? parent.height : control.frameHeight)
        implicitHeight: control.contentHeight

        FontMetrics {
            id: titleMetrics
            font: D.DTK.fontManager.t6
        }

        Shortcut {
            sequences: [StandardKey.Cancel]
            enabled: control.closeOnEscape
            onActivated: control.close()
        }
    }

    onVisibleChanged: {
        if (visible)
            opened()
        else
            closed()
    }
}
