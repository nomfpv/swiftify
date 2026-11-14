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
import QtQuick.Templates as T
import Swiftify

// a library shortcut on home (HomeLibraryShortcut)
T.AbstractButton {
    id: root

    property string title
    property string subtitle
    property string symbol
    property string iconShape: "cookie9"
    /// keeps its shape with no shapes: the favourite songs' heart
    property bool keepsShape: false

    implicitHeight: 64
    hoverEnabled: true
    // click focus would let other mouse buttons grab and press it
    focusPolicy: Qt.TabFocus
    scale: down ? 0.95 : (hovered ? 1.02 : 1)

    Behavior on scale {
        enabled: !Appearance.performanceMode
        Bounce {}
    }

    // hovered, its edge turns to running scallops; under the life is strange
    // theme, an index card taped into the journal, straightening under the
    // pointer
    background: Item {
        Item {
            anchors.fill: parent
            visible: Lis.active
            rotation: root.hovered ? 0 : Lis.tilt(root.title, 1.6)

            Behavior on rotation {
                NumberAnimation { duration: Appearance.duration(180); easing.type: Easing.OutCubic }
            }

            SoftShadow {
                anchors.fill: card
                radius: 1
                blur: 8
                offset: Qt.vector2d(1, 3)
                color: Qt.rgba(0, 0, 0, 0.18)
            }
            Rectangle {
                id: card
                anchors.fill: parent
                radius: 1
                antialiasing: true
                color: Lis.dark ? "#26252a" : "#fffdf5"

                // the card's rules: a red one down the side, blue across
                Repeater {
                    model: Math.floor(card.height / 16)
                    Rectangle {
                        required property int index
                        x: 0
                        y: 14 + index * 16
                        width: card.width
                        height: 1
                        color: Qt.rgba(0.36, 0.55, 0.8, Lis.dark ? 0.12 : 0.22)
                    }
                }
                Rectangle {
                    x: 30
                    width: 1
                    height: card.height
                    color: Qt.rgba(0.85, 0.3, 0.3, 0.35)
                }
                Rectangle {
                    anchors.fill: parent
                    color: Qt.alpha("#f3d93b", root.hovered ? 0.18 : 0)
                }
            }
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.horizontalCenterOffset: Lis.tilt(root.title + "tape", 30)
                y: -7
                width: 74
                height: 16
                rotation: Lis.tilt(root.title + "t", 5)
                source: Lis.asset("tape.png")
                opacity: 0.85
            }
        }

        WavyClip {
            anchors.fill: parent
            visible: !Lis.active
            radius: 16
            wavy: root.hovered
            depth: 2.5
            wavelength: 18

            Rectangle {
                anchors.fill: parent
                radius: 16
                // two steps up from the page (surfaceContainerLow), so it stands off it
                color: root.hovered ? Appearance.colors.surfaceContainerHighest : Appearance.colors.surfaceContainerHigh

                Behavior on color {
                    ElementMoveFastColor {}
                }
            }
        }
    }

    contentItem: Item {
        rotation: Lis.active && !root.hovered ? Lis.tilt(root.title, 1.6) : 0

        ShapeIcon {
            id: badge
            visible: !Lis.active
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            size: 44
            iconSize: 21
            shape: root.iconShape
            keepsShape: root.keepsShape
            symbol: root.symbol
            color: Appearance.colors.primaryContainer
            iconColor: Appearance.colors.onPrimaryContainer
            hovered: root.hovered
        }

        Column {
            anchors.left: Lis.active ? parent.left : badge.right
            anchors.leftMargin: Lis.active ? 42 : 12
            anchors.right: chevron.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            StyledText {
                width: parent.width
                text: root.title
                elide: Text.ElideRight
                font.pixelSize: Lis.active ? Appearance.fontSize.larger : Appearance.fontSize.small
                font.weight: Lis.active ? Font.Normal : Font.DemiBold
                color: Lis.active ? (Lis.dark ? "#ffffff" : "#1f3b6e") : Appearance.colors.onSurface
            }
            StyledText {
                width: parent.width
                text: root.subtitle
                elide: Text.ElideRight
                font.pixelSize: Appearance.fontSize.smaller
                color: Appearance.colors.onSurfaceVariant
            }
        }

        MaterialSymbol {
            id: chevron
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: Lis.active ? "arrow_right_alt" : "chevron_right"
            iconSize: Lis.active ? 24 : 18
            color: Lis.active ? Appearance.colors.onSurfaceVariant : Appearance.colors.outline
        }
    }

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }
}
