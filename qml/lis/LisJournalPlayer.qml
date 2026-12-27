pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Templates as T
import Swiftify

// the immersive player as max's open journal (life is strange theme): on the
// left page, today's entry, the song's photo taped in and its name written
// under it; on the right, the lyrics on a sheet of lined paper or what plays
// next as a list; along the bottom, a taped strip with the controls.
Item {
    id: root

    readonly property real spreadRatio: 1366 / 644
    readonly property string page: Lis.store.journalPage

    Item {
        id: spread
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -strip.height / 2
        width: Math.min(parent.width * 0.94, (parent.height - strip.height - 40) * root.spreadRatio)
        height: width / root.spreadRatio

        SoftShadow {
            anchors.fill: parent
            radius: 4
            blur: 30
            offset: Qt.vector2d(0, 14)
            color: Qt.rgba(0, 0, 0, 0.55)
        }
        Image {
            anchors.fill: parent
            source: Lis.asset("journal_spread.jpg")
            smooth: true
        }

        // --- the left page: today's entry ---------------------------------------

        Item {
            id: left
            x: parent.width * 0.06
            y: parent.height * 0.07
            width: parent.width * 0.4
            height: parent.height * 0.86

            StyledText {
                id: date
                text: Qt.formatDate(Lis.day, "MMMM d")
                color: "#2e2a26"
                font.pixelSize: Math.round(spread.height * 0.05)
            }
            StyledText {
                anchors.top: date.bottom
                anchors.topMargin: 2
                text: qsTr("Now playing:")
                color: "#5a5248"
                font.pixelSize: Math.round(spread.height * 0.038)
            }

            // the photo, taped in at a slant
            Item {
                id: photo
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.horizontalCenterOffset: -parent.width * 0.06
                y: parent.height * 0.2
                width: Math.min(parent.width * 0.62, parent.height * 0.5)
                height: width * 1.2
                rotation: -3

                SoftShadow {
                    anchors.fill: parent
                    radius: 2
                    blur: 12
                    offset: Qt.vector2d(0, 5)
                    color: Qt.rgba(0, 0, 0, 0.3)
                }
                Rectangle {
                    anchors.fill: parent
                    color: "#fbf8f1"
                }
                ArtworkImage {
                    x: parent.width * 0.06
                    y: x
                    width: parent.width - 2 * x
                    height: width
                    radius: 1
                    source: Player.currentSong.artworkUrl
                    crossfade: true
                }
                StyledText {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: parent.height * 0.04
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    leftPadding: 8
                    rightPadding: 8
                    text: Player.currentSong.name
                    color: "#2e2a26"
                    font.pixelSize: Math.round(photo.width * 0.075)
                }
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: -height / 2
                    width: parent.width * 0.5
                    height: width * 0.19
                    rotation: 4
                    source: Lis.asset("tape.png")
                }
            }

            LisButterfly {
                anchors.left: photo.right
                anchors.leftMargin: 6
                y: photo.y + photo.height * 0.65
                implicitWidth: Math.round(spread.height * 0.11)
                rotation: 14
                flapping: Player.playing && Lis.ambient
                beat: 1300
            }

            Column {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: photo.bottom
                anchors.topMargin: parent.height * 0.05
                spacing: 2

                StyledText {
                    width: parent.width
                    elide: Text.ElideRight
                    text: Player.currentSong.name
                    color: "#2e2a26"
                    font.pixelSize: Math.round(spread.height * 0.055)
                }
                StyledText {
                    width: parent.width
                    elide: Text.ElideRight
                    text: Player.currentSong.artists
                    color: "#5a5248"
                    font.pixelSize: Math.round(spread.height * 0.04)
                }
            }
        }

        // --- the right page: lyrics or what plays next ---------------------------------

        Item {
            id: right
            x: parent.width * 0.53
            y: parent.height * 0.06
            width: parent.width * 0.4
            height: parent.height * 0.88

            // which: two sticky notes to choose
            Row {
                id: pageChoice
                anchors.right: parent.right
                spacing: 8
                z: 2

                Repeater {
                    model: [{ key: "lyrics", label: qsTr("lyrics") }, { key: "queue", label: qsTr("up next") }]

                    T.AbstractButton {
                        id: choice
                        required property var modelData
                        readonly property bool chosen: root.page === modelData.key
                        width: choiceText.implicitWidth + 20
                        height: choiceText.implicitHeight + 8
                        rotation: chosen ? -2 : 2
                        text: modelData.label
                        focusPolicy: Qt.TabFocus
                        Accessible.role: Accessible.PageTab
                        Accessible.selected: chosen
                        onClicked: Lis.store.journalPage = modelData.key

                        Rectangle {
                            anchors.fill: parent
                            antialiasing: true
                            color: choice.chosen ? "#f5e23a" : "#efe9d9"
                            border.width: choice.visualFocus ? 2 : 0
                            border.color: "#2a74bd"
                        }

                        StyledText {
                            id: choiceText
                            anchors.centerIn: parent
                            text: choice.text
                            color: "#2e2a26"
                            font.pixelSize: Math.round(spread.height * 0.035)
                        }
                        HoverHandler {
                            cursorShape: Qt.PointingHandCursor
                        }
                    }
                }
            }

            LyricsPanel {
                anchors.fill: parent
                anchors.topMargin: pageChoice.height + 10
                visible: root.page === "lyrics"
                paper: true
                // the spread is the journal's light pages on both sides, so
                // the sheet taped to it is too
                darkPaper: false
            }

            // what plays next, as a list written down the page
            ListView {
                anchors.fill: parent
                anchors.topMargin: pageChoice.height + 18
                visible: root.page === "queue"
                clip: true
                model: Player.upNext
                spacing: 4
                header: StyledText {
                    bottomPadding: 8
                    text: qsTr("Up next:")
                    color: "#2e2a26"
                    font.pixelSize: Math.round(spread.height * 0.048)
                }
                delegate: Item {
                    id: entry
                    required property int index
                    required property string name
                    required property string artists
                    required property var song
                    width: ListView.view.width
                    height: entryText.implicitHeight + 8

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 1
                        color: Qt.rgba(0.36, 0.55, 0.82, 0.32)
                    }
                    Rectangle {
                        anchors.fill: parent
                        anchors.bottomMargin: 2
                        radius: 3
                        visible: entryHover.hovered
                        color: Qt.rgba(0.96, 0.85, 0.2, 0.45)
                    }
                    StyledText {
                        id: entryText
                        width: parent.width
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        text: "☐  " + entry.name + "  -  " + entry.artists
                        color: "#2e2a26"
                        font.pixelSize: Math.round(spread.height * 0.036)
                    }
                    HoverHandler {
                        id: entryHover
                        cursorShape: Qt.PointingHandCursor
                    }
                    TapHandler {
                        onTapped: Player.playFromQueue(entry.song)
                    }
                }
            }
        }
    }

    // --- the strip along the bottom: the controls ---------------------------------

    Item {
        id: strip
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: spread.bottom
        anchors.topMargin: 14
        width: Math.min(parent.width * 0.8, Math.max(controls.implicitWidth + 60, 560))
        height: 118
        rotation: -0.6

        SoftShadow {
            anchors.fill: paper
            radius: 2
            blur: 14
            offset: Qt.vector2d(0, 5)
            color: Qt.rgba(0, 0, 0, 0.4)
        }
        Rectangle {
            id: paper
            anchors.fill: parent
            radius: 2
            color: "#f4ecda"

            Image {
                anchors.fill: parent
                source: Lis.asset("parchment.jpg")
                fillMode: Image.PreserveAspectCrop
                opacity: 0.5
            }
        }
        Image {
            x: -width * 0.3
            y: parent.height * 0.3
            width: 80
            height: 16
            rotation: -60
            source: Lis.asset("tape.png")
        }
        Image {
            x: parent.width - width * 0.7
            y: parent.height * 0.3
            width: 80
            height: 16
            rotation: 60
            source: Lis.asset("tape.png")
        }

        SeekBar {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 22
            anchors.topMargin: 10
            height: 20
            lisInk: "#2e2a26"
        }

        LisHudTransport {
            id: controls
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 4
            ink: "#2e2a26"
            spacing: 18
        }
    }
}
