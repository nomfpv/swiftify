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

// a shelf's heading: a symbol on a shape, the title drawn round, and a
// squiggle running on to "See All". hovering the heading turns the shape.
Item {
    id: root

    property string title
    property string symbol
    property string iconShape: "cookie9"
    property bool showsSeeAll: false
    signal seeAll()

    implicitHeight: 40
    implicitWidth: titleText.x + titleText.implicitWidth

    HoverHandler {
        id: hover
    }

    ShapeIcon {
        id: badge
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        // the life is strange theme heads its shelves in handwriting alone
        visible: root.symbol.length > 0 && !Lis.active
        size: 34
        iconSize: 18
        shape: root.iconShape
        symbol: root.symbol
        hovered: hover.hovered
    }

    TitleText {
        id: titleText
        objectName: "sectionTitle"
        x: badge.visible ? badge.width + 12 : 0
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, Math.max(0, (seeAll.visible ? seeAll.x - 12 : root.width) - x))
        text: root.title
        elide: Text.ElideRight
        font.pixelSize: root.width < 320 ? Appearance.fontSize.larger : Appearance.fontSize.title
        rotation: Lis.active ? Lis.tilt(root.title, 1.2) : 0
    }

    // underlined twice, by hand, under the life is strange theme
    Repeater {
        model: Lis.active ? 2 : 0
        Rectangle {
            required property int index
            x: titleText.x + index * 6
            y: titleText.y + titleText.height - 2 + index * 4
            width: titleText.contentWidth * (index === 0 ? 1.04 : 0.8)
            height: index === 0 ? 1.8 : 1.3
            rotation: Lis.tilt(root.title + index, 1.1)
            antialiasing: true
            color: Lis.dark ? "#d8d2c6" : "#8a3b2e"
            opacity: index === 0 ? 0.75 : 0.5
        }
    }

    WavyLine {
        anchors.left: titleText.right
        anchors.leftMargin: 16
        anchors.right: seeAll.visible ? seeAll.left : parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        height: 8
        visible: width > 24 && !Lis.active
        color: Appearance.colors.outlineVariant
    }

    TextButton {
        id: seeAll
        objectName: "sectionSeeAll"
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: root.showsSeeAll
        variant: Lis.active ? TextButton.Text : TextButton.Tonal
        symbol: "arrow_forward"
        text: Lis.active ? qsTr("see all") : qsTr("See All")
        iconOnly: root.width < titleText.x + titleText.implicitWidth + naturalWidth + 24
        compactSize: root.width < 280 ? 32 : 40
        onClicked: root.seeAll()
    }
}
