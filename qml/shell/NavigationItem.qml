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

// a navigation drawer row: material 3's pill indicator behind the selected
// one, opening from the middle and going wavy under the pointer, its
// icon popping onto a shape of its own; a state layer on hover, and room for
// a trailing control.
T.AbstractButton {
    id: root

    property string symbol
    property url artworkUrl
    property string fallbackKey: text
    property bool selected: false
    property bool showArtwork: false
    /// the shape the icon sits on while selected
    property string iconShape: "cookie9"
    /// keeps its shape with no shapes: the favourite songs' heart
    property bool keepsShape: false
    property alias trailing: trailingSlot.data
    property int indent: 0
    /// the journal's yellow tab, on its light pages
    readonly property bool lisHighlighter: Lis.active && !Lis.dark
    /// under the life is strange theme the drawer is the journal's contents,
    /// written out by hand: no pill or icons, the page's own entry ringed in
    /// pen, a stroke of highlighter under the pointer
    readonly property bool lisContents: Lis.active

    implicitHeight: 40
    hoverEnabled: true
    focusPolicy: Qt.TabFocus

    background: Item {
        // the state layer of an unselected row
        Rectangle {
            anchors.fill: parent
            visible: !root.lisContents
            radius: Appearance.rounding.full
            color: !root.selected && root.down ? Appearance.colors.layer1Active
                 : Qt.alpha(Appearance.colors.layer1Hover, !root.selected && root.hovered ? 1 : 0)

            Behavior on color {
                ElementMoveFastColor {}
            }
        }

        // the selected pill. it opens from the middle on a quick ease that
        // stops at the row's edges: the row is as wide as the drawer, and a
        // spring past its width carried the pill out of the drawer
        WavyClip {
            id: pill

            property real openness: root.selected ? 1 : 0

            anchors.centerIn: parent
            width: parent.width * (0.35 + 0.65 * Math.min(openness, 1))
            height: parent.height
            opacity: root.selected ? 1 : 0
            visible: opacity > 0 && !root.lisContents
            // under the life is strange theme, a stroke of highlighter like
            // the journal's tabs
            radius: Lis.active ? 4 : height / 2
            rotation: Lis.active ? -0.8 : 0
            wavy: root.selected && root.hovered && !Lis.active
            depth: 2
            wavelength: 14

            Behavior on openness {
                enabled: !Appearance.performanceMode
                ElementMove {}
            }
            Behavior on opacity {
                NumberAnimation { duration: Appearance.duration(160); easing.type: Easing.OutCubic }
            }

            Rectangle {
                anchors.fill: parent
                radius: Lis.active ? 4 : height / 2
                color: root.lisHighlighter ? (root.down ? "#e6c92a" : root.hovered ? "#f7e35a" : "#f3d93b")
                     : root.down ? Appearance.colors.secondaryContainerActive
                     : root.hovered ? Appearance.colors.secondaryContainerHover : Appearance.colors.secondaryContainer

                Behavior on color {
                    ElementMoveFastColor {}
                }
            }
        }

        // the life is strange theme's highlighter, as far as the words go
        Rectangle {
            visible: root.lisContents
            x: label.parent.x + label.x - 6
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 3
            width: label.contentWidth + 12
            height: parent.height * 0.42
            radius: 2
            rotation: Lis.tilt(root.text, 1.2)
            antialiasing: true
            color: Qt.alpha("#f3d93b", Lis.dark ? 0.25 : 0.55)
            opacity: root.hovered || root.down ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: Appearance.duration(140) }
            }
        }
        // and its pen, round the page that is open
        Loader {
            active: root.lisContents && root.selected
            x: label.parent.x + label.x - 12
            anchors.verticalCenter: parent.verticalCenter
            width: label.contentWidth + 24
            height: parent.height + 2
            sourceComponent: LisSketchCircle {
                color: Lis.dark ? "#e9e4da" : "#2b4f8c"
                strokeWidth: 1.7
                wobble: 2.2
                boiling: root.hovered
                seed: Lis.seedOf(root.text) % 97
            }
        }

        Rectangle {
            anchors.fill: parent
            visible: root.visualFocus
            radius: Appearance.rounding.full
            color: "transparent"
            border.width: 2
            border.color: Appearance.colors.secondary
        }
    }

    contentItem: Item {
        Row {
            anchors.left: parent.left
            anchors.leftMargin: 16 + root.indent
            anchors.right: trailingSlot.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12

            Item {
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.showArtwork && !root.lisContents
                width: 24
                height: 24

                MaterialSymbol {
                    anchors.centerIn: parent
                    Reveal.shown: !root.selected
                    text: root.symbol
                    iconSize: 22
                    weight: root.hovered ? 600 : 400
                    color: Appearance.colors.onSurfaceVariant
                }
                ShapeIcon {
                    anchors.centerIn: parent
                    Reveal.shown: root.selected
                    Reveal.overshoot: 2.4
                    size: 30
                    iconSize: 17
                    shape: root.iconShape
                    keepsShape: root.keepsShape
                    symbol: root.symbol
                    color: Appearance.colors.primary
                    iconColor: Appearance.colors.onPrimary
                    hovered: root.hovered
                }
            }

            ArtworkImage {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.showArtwork
                width: 24
                height: 24
                radius: root.lisContents ? 0 : 5
                rotation: root.lisContents ? Lis.tilt(root.fallbackKey, 5) : 0
                source: root.artworkUrl
                fallbackKey: root.fallbackKey

                // a snapshot stuck in by its border, under the life is strange theme
                Rectangle {
                    visible: root.lisContents
                    z: -1
                    anchors.fill: parent
                    anchors.margins: -2
                    anchors.bottomMargin: -5
                    color: "#fbf8f1"
                    border.width: 1
                    border.color: Qt.rgba(0, 0, 0, 0.12)
                }
            }

            StyledText {
                id: label
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - (root.lisContents && !root.showArtwork ? 0 : 36)
                text: root.text
                elide: Text.ElideRight
                font.pixelSize: root.lisContents && !root.showArtwork ? Appearance.fontSize.normal : Appearance.fontSize.small
                font.weight: root.lisContents ? Font.Normal : root.selected ? Font.DemiBold : Font.Medium
                color: root.lisContents ? (root.selected ? (Lis.dark ? "#ffffff" : "#1f3b6e") : Appearance.colors.onSurface)
                     : root.selected ? (root.lisHighlighter ? "#2e2a26" : Appearance.colors.onSecondaryContainer)
                                     : Appearance.colors.onSurface
            }
        }

        Row {
            id: trailingSlot
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
        }
    }

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }
}
