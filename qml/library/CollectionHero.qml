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

// the head of a playlist, album, artist or favourites page: glowing artwork
// on a soft burst in its own colour, beside a kind chip, the title, a
// description and the facts as chips, with the page's buttons underneath.
Item {
    id: root

    property url artworkUrl
    property bool circular: false
    property string kind
    property string title
    property string fallbackKey: title
    property string description
    property string facts
    property real titleSize: 34
    property alias actions: actionSlot.data
    property alias artwork: artworkSlot.data
    readonly property real sideArtworkSpace: width - 2 * Appearance.sizes.pageMargin - 24 - 220
    readonly property bool stacked: sideArtworkSpace < 160
    readonly property real artworkSize: stacked ? Math.min(176, (width - 2 * Appearance.sizes.pageMargin) * 0.5)
                                              : Math.min(Appearance.sizes.headerArtwork, sideArtworkSpace)

    /// the polaroid's strip, under the life is strange theme
    readonly property real polaroidExtra: Lis.active && !circular ? artworkSize * 0.25 : 0

    implicitHeight: stacked ? artworkSize + polaroidExtra + details.implicitHeight + 100
                            : Math.max(artworkSize + polaroidExtra, details.implicitHeight) + 80

    // the collection's own scatter of faint shapes, behind it all
    Stickers {
        anchors.fill: parent
        key: root.kind + root.title
        count: 5
        minimumSize: 80
        maximumSize: 230
    }

    Item {
        id: artworkBox
        // how the page host finds it, to fly its cover home on the way back
        objectName: "heroArtwork"
        x: Appearance.sizes.pageMargin
        y: 40
        width: root.artworkSize
        height: width

        /// a clicked cover is flying in to land here; until it does, the
        /// page's own stays hidden under it
        readonly property bool awaitingFlight: UiState.heroTarget === artworkBox
        readonly property bool ready: artworkSlot.children.length > 0 || cover.ready

        Component.onCompleted: UiState.claimHero(artworkBox)

        // under the life is strange theme, a splash of the journal's
        // watercolour behind a polaroid, pinned to the page
        Image {
            visible: Lis.active
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: parent.width * 0.12
            width: parent.width * 1.75
            height: width * 247 / 255
            source: Lis.asset(Lis.seedOf(root.title) % 2 === 0 ? "watercolor_purple.png" : "watercolor_pink_blue.png")
            fillMode: Image.PreserveAspectFit
            rotation: Lis.tilt(root.title, 25)
            opacity: Lis.dark ? 0.55 : 0.75
            smooth: true
        }
        Rectangle {
            visible: Lis.active && !root.circular
            x: -parent.width * 0.06
            y: -parent.width * 0.06
            width: parent.width * 1.12
            height: parent.height * 1.3
            radius: 2
            color: Lis.dark ? "#e8e3d8" : "#fcf9f2"

            StyledText {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 8
                height: parent.height * 0.16
                text: root.title
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
                color: "#2e2a26"
                font.pixelSize: Math.round(root.artworkSize * 0.09)
            }
        }

        Binding {
            target: UiState
            property: "heroReady"
            value: artworkBox.ready
            when: artworkBox.awaitingFlight
        }


        ArtworkGlow {
            anchors.fill: parent
            visible: artworkSlot.children.length === 0
            opacity: artworkBox.awaitingFlight ? 0 : 1
            source: root.artworkUrl
            circular: root.circular
            intensity: 0.24
            glowRadius: 30

            Behavior on opacity {
                NumberAnimation { duration: Appearance.duration(320); easing.type: Easing.OutCubic }
            }
        }

        ArtworkImage {
            id: cover
            anchors.fill: parent
            visible: artworkSlot.children.length === 0
            opacity: artworkBox.awaitingFlight ? 0 : 1
            source: root.artworkUrl
            fallbackKey: root.fallbackKey
            circular: root.circular
        }

        Item {
            id: artworkSlot
            anchors.fill: parent
            opacity: artworkBox.awaitingFlight ? 0 : 1
        }

        Image {
            visible: Lis.active
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.circular ? -6 : -parent.width * 0.06 - 4
            width: 30
            height: 28
            source: Lis.asset("pushpin.png")
            smooth: true
            mipmap: true
        }
    }

    Column {
        id: details
        objectName: "heroDetails"
        x: root.stacked ? Appearance.sizes.pageMargin : artworkBox.x + artworkBox.width + 24
        y: root.stacked ? artworkBox.y + artworkBox.height + root.polaroidExtra + 20
                        : 40 + Math.max(0, artworkBox.height - implicitHeight)
        width: Math.max(0, root.width - x - Appearance.sizes.pageMargin)
        spacing: 9

        // the kind, as a chip with a symbol (a strip of label tape under the
        // life is strange theme)
        Rectangle {
            width: Math.min(parent.width, kindRow.implicitWidth + 20)
            height: 26
            radius: Lis.active ? 2 : height / 2
            rotation: Lis.active ? -1.5 : 0
            antialiasing: true
            color: Appearance.colors.primaryContainer

            Row {
                id: kindRow
                anchors.centerIn: parent
                spacing: 5

                MaterialSymbol {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.kind === "ALBUM" ? "album" : root.kind === "ARTIST" ? "person"
                        : root.kind === "LOCAL FILES" ? "folder" : "queue_music"
                    iconSize: 15
                    fill: 1
                    color: Appearance.colors.onPrimaryContainer
                }
                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTranslate("CollectionKind", root.kind)
                    font.pixelSize: Appearance.fontSize.smallest
                    font.weight: Font.Bold
                    font.letterSpacing: 0.8
                    color: Appearance.colors.onPrimaryContainer
                }
            }
        }

        TitleText {
            width: parent.width
            text: root.title
            maximumLineCount: 2
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            font.pixelSize: Lis.active ? Math.round(root.titleSize * 1.15) : root.titleSize
            font.weight: Lis.active ? Font.Medium : Font.Bold
        }

        StyledText {
            width: parent.width
            visible: root.description.length > 0
            text: root.description
            maximumLineCount: 3
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            color: Appearance.colors.onSurfaceVariant
        }

        // the facts, a chip each
        Flow {
            width: parent.width
            visible: root.facts.length > 0
            spacing: 6

            Repeater {
                model: root.facts.split("  •  ")

                Rectangle {
                    id: chip

                    required property string modelData

                    visible: modelData.length > 0
                    width: Math.min(parent.width, factText.implicitWidth + 18)
                    height: 24
                    radius: Lis.active ? 2 : height / 2
                    color: Appearance.colors.surfaceContainerHigh

                    StyledText {
                        id: factText
                        anchors.centerIn: parent
                        width: Math.max(0, parent.width - 18)
                        elide: Text.ElideRight
                        text: chip.modelData
                        font.pixelSize: Appearance.fontSize.smaller
                        color: Appearance.colors.onSurfaceVariant
                    }
                }
            }
        }

        Flow {
            id: actionSlot
            objectName: "heroActions"
            width: parent.width
            readonly property bool compactActions: width < 130
            readonly property real actionSize: Math.max(28, Math.min(48, (width - 30) / 4))
            topPadding: 6
            spacing: 10
        }
    }
}
