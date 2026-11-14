/*
 * Swiftify, a spotify player for desktop
 * Copyright (C) 2026  shred0s
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// a group's heading in the drawer: its name, and a squiggle running on to
// whatever sits at the end of the row.
Item {
    id: root

    property string text
    property alias trailing: trailingSlot.data

    implicitHeight: 36
    implicitWidth: label.implicitWidth + 32

    StyledText {
        id: label
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        // a heading of the journal's contents under the life is strange
        // theme, underlined by hand
        text: Lis.active ? root.text + ":" : root.text
        font.pixelSize: Lis.active ? Appearance.fontSize.large : Appearance.fontSize.smaller
        font.weight: Lis.active ? Font.Normal : Font.DemiBold
        color: Lis.active ? (Lis.dark ? "#c9c3b8" : "#8a3b2e") : Appearance.colors.onSurfaceVariant
        rotation: Lis.active ? Lis.tilt(root.text, 1.5) : 0
    }

    WavyLine {
        visible: !Lis.active
        anchors.left: label.right
        anchors.leftMargin: 10
        anchors.right: trailingSlot.left
        anchors.rightMargin: trailingSlot.width > 0 ? 6 : 12
        anchors.verticalCenter: parent.verticalCenter
        color: Appearance.colors.outlineVariant
    }

    Rectangle {
        visible: Lis.active
        anchors.left: label.left
        anchors.top: label.bottom
        anchors.topMargin: -3
        width: label.contentWidth + 4
        height: 1.6
        rotation: Lis.tilt(root.text + "_", 1.4)
        antialiasing: true
        color: label.color
        opacity: 0.7
    }

    Row {
        id: trailingSlot
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
    }
}
