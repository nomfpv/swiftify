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

// the catchphrase pill: a sparkle and a phrase, gone after a couple of seconds.
Item {
    id: root

    property string text
    /// when it was said, for the life is strange theme's text message
    property string sentAt
    function show(message: string) {
        root.text = message
        root.sentAt = Qt.formatDateTime(new Date(), "MM/dd  h:mmap").toLowerCase()
        root.opacity = 1
        root.scale = 1
        hide.restart()
    }

    implicitWidth: Lis.active ? message.implicitWidth : row.implicitWidth + 36
    implicitHeight: Lis.active ? message.implicitHeight : 48
    visible: opacity > 0
    opacity: 0
    scale: 0.9

    Behavior on opacity {
        NumberAnimation { duration: Appearance.duration(250); easing.type: Easing.OutCubic }
    }
    Behavior on scale {
        ElementMoveSmall {}
    }

    Timer {
        id: hide
        interval: 2200
        onTriggered: {
            root.opacity = 0
            root.scale = 0.9
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: !Lis.active
        radius: height / 2
        color: Appearance.colors.inverseSurface
    }

    // under the life is strange theme, a text on max's phone: her picture,
    // the words on the orange of her messages, and when she sent it
    Row {
        id: message
        visible: Lis.active
        spacing: 10

        Image {
            width: 44
            height: 44
            source: Lis.asset("avatar_max.png")
            smooth: true
        }

        Rectangle {
            width: Math.max(180, words.implicitWidth + 28)
            height: words.implicitHeight + stamp.implicitHeight + 22
            color: "#f39a24"

            StyledText {
                id: words
                x: 14
                y: 9
                text: root.text
                color: "white"
                font.pixelSize: Appearance.fontSize.normal
            }

            StyledText {
                id: stamp
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 6
                text: root.sentAt
                color: "#2e2a26"
                font.pixelSize: Appearance.fontSize.smaller
            }
        }
    }

    Row {
        id: row
        visible: !Lis.active
        anchors.centerIn: parent
        spacing: 10

        ShapeIcon {
            anchors.verticalCenter: parent.verticalCenter
            size: 30
            iconSize: 17
            shape: "softBurst"
            symbol: "auto_awesome"
            color: Appearance.colors.inversePrimary
            iconColor: Appearance.colors.inverseSurface
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: Appearance.colors.inverseOnSurface
            font.pixelSize: Appearance.fontSize.normal
            font.weight: Font.DemiBold
        }
    }
}
