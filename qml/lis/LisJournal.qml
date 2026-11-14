pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// max's journal (life is strange theme), open over the window as the game's
// journal menu is: its tabs along the top, the open spread, "back" on the
// taped strip in the corner. the photos tab keeps the optional photos (the
// theme's easter eggs) as polaroids, blank ones with a hint stuck on; the sms
// tab the texts max has had; the book tab the objectives, day by day.
Item {
    id: root

    // the tab open, kept with the theme so the book's own tabs can open it at one
    property alias tab: tabState.value
    QtObject {
        id: tabState
        property string value: Lis.journalTab
        onValueChanged: Lis.journalTab = value
    }

    signal closed()

    focus: true
    Keys.onEscapePressed: root.closed()

    // the window behind, dimmed; a click outside the journal closes it
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0.03, 0.03, 0.05, 0.72)

        MouseArea {
            anchors.fill: parent
            onClicked: root.closed()
            onWheel: (wheel) => wheel.accepted = true
        }
    }

    Item {
        id: spread
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.94, (parent.height - 90) * 1366 / 644)
        height: width * 644 / 1366

        // the journal swallows its own clicks
        MouseArea {
            anchors.fill: parent
            onWheel: (wheel) => wheel.accepted = false
        }

        SoftShadow {
            anchors.fill: parent
            radius: 4
            blur: 30
            offset: Qt.vector2d(0, 14)
            color: Qt.rgba(0, 0, 0, 0.6)
        }
        Image {
            anchors.fill: parent
            source: Lis.asset("journal_spread.jpg")
            smooth: true
        }

        // the tabs, along the top edge
        Row {
            x: parent.width * 0.06
            anchors.bottom: parent.top
            anchors.bottomMargin: -6
            spacing: -4

            Repeater {
                model: [{ key: "photos", picture: "tab_photos" }, { key: "sms", picture: "tab_sms" },
                        { key: "objectives", picture: "tab_book" }]

                Image {
                    id: tabImage
                    required property var modelData
                    readonly property bool chosen: root.tab === modelData.key
                    readonly property bool hasActive: modelData.key !== "sms"
                    height: 48
                    width: height * 76 / 54
                    y: chosen ? 6 : 0
                    source: Lis.asset(modelData.picture + (chosen && hasActive ? "_active" : "") + ".png")
                    smooth: true
                    mipmap: true

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 6
                        visible: tabImage.chosen && !tabImage.hasActive
                        color: Qt.rgba(0.96, 0.89, 0.23, 0.55)
                        radius: 3
                    }
                    TapHandler {
                        onTapped: root.tab = tabImage.modelData.key
                    }
                    HoverHandler {
                        cursorShape: Qt.PointingHandCursor
                    }
                }
            }
        }

        // --- optional photos --------------------------------------------------------

        Item {
            anchors.fill: parent
            anchors.leftMargin: parent.width * 0.05
            anchors.rightMargin: parent.width * 0.05
            anchors.topMargin: parent.height * 0.05
            anchors.bottomMargin: parent.height * 0.06
            visible: root.tab === "photos"

            StyledText {
                id: photosTitle
                text: qsTr("Optional Photos  %1/%2").arg(Lis.foundCount).arg(Lis.eggs.length)
                color: "#2e2a26"
                font.pixelSize: Math.round(spread.height * 0.05)
            }

            GridView {
                id: photos
                anchors.fill: parent
                anchors.topMargin: photosTitle.height + 10
                clip: true
                model: Lis.eggs
                readonly property int columns: Math.max(4, Math.floor(width / 150))
                cellWidth: width / columns
                cellHeight: cellWidth * 1.3
                boundsBehavior: Flickable.StopAtBounds

                delegate: Item {
                    id: slot
                    required property var modelData
                    required property int index
                    readonly property bool found: Lis.isFound(modelData.id)
                    width: photos.cellWidth
                    height: photos.cellHeight

                    Item {
                        id: polaroid
                        anchors.centerIn: parent
                        width: parent.width * 0.82
                        height: width * 1.2
                        rotation: Lis.tilt(slot.modelData.id, 4)

                        SoftShadow {
                            anchors.fill: parent
                            radius: 2
                            blur: 8
                            offset: Qt.vector2d(0, 3)
                            color: Qt.rgba(0, 0, 0, 0.25)
                        }
                        Rectangle {
                            anchors.fill: parent
                            color: "#fbf8f1"
                        }
                        Rectangle {
                            id: frame
                            x: parent.width * 0.07
                            y: x
                            width: parent.width - 2 * x
                            height: width
                            color: slot.found ? "transparent" : "#d9d3c4"

                            Image {
                                anchors.fill: parent
                                visible: slot.found
                                source: slot.found ? Lis.asset(slot.modelData.image) : ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                smooth: true
                                mipmap: true
                            }
                            StyledText {
                                anchors.centerIn: parent
                                visible: !slot.found
                                text: "?"
                                color: "#8a8377"
                                font.pixelSize: Math.round(parent.height * 0.4)
                            }
                        }
                        StyledText {
                            anchors.top: frame.bottom
                            anchors.bottom: parent.bottom
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                            leftPadding: 4
                            rightPadding: 4
                            text: slot.found ? slot.modelData.title : "???"
                            color: "#2e2a26"
                            font.pixelSize: Math.max(11, Math.round(polaroid.width * 0.085))
                        }
                    }

                    // a blank one has its hint stuck on it
                    Rectangle {
                        visible: !slot.found && hintHover.hovered
                        z: 3
                        anchors.horizontalCenter: polaroid.horizontalCenter
                        y: polaroid.y + polaroid.height * 0.25
                        width: Math.min(photos.cellWidth * 1.4, hint.implicitWidth + 20)
                        height: hint.implicitHeight + 16
                        rotation: 3
                        color: "#f5e64a"

                        StyledText {
                            id: hint
                            x: 10
                            y: 8
                            width: Math.min(photos.cellWidth * 1.4 - 20, implicitWidth)
                            wrapMode: Text.Wrap
                            text: slot.modelData.hint
                            color: "#2e2a26"
                            font.pixelSize: Appearance.fontSize.small
                        }
                    }
                    StyledText {
                        visible: slot.found
                        anchors.horizontalCenter: polaroid.horizontalCenter
                        anchors.top: polaroid.bottom
                        anchors.topMargin: -2
                        text: slot.found ? Qt.formatDate(new Date(Lis.found[slot.modelData.id]), "MMM d") : ""
                        color: "#6a6156"
                        font.pixelSize: Appearance.fontSize.smaller
                    }
                    HoverHandler {
                        id: hintHover
                    }
                }
            }
        }

        // --- texts ----------------------------------------------------------------

        Item {
            anchors.fill: parent
            anchors.leftMargin: parent.width * 0.06
            anchors.rightMargin: parent.width * 0.06
            anchors.topMargin: parent.height * 0.05
            anchors.bottomMargin: parent.height * 0.06
            visible: root.tab === "sms"

            StyledText {
                id: smsTitle
                text: qsTr("SMS")
                color: "#2e2a26"
                font.pixelSize: Math.round(spread.height * 0.05)
            }
            StyledText {
                anchors.centerIn: parent
                visible: Lis.receivedTexts.length === 0
                text: qsTr("No texts yet... Chloe? Warren? Anyone?")
                color: "#6a6156"
                font.pixelSize: Appearance.fontSize.larger
            }

            ListView {
                anchors.fill: parent
                anchors.topMargin: smsTitle.height + 10
                clip: true
                spacing: 10
                model: Lis.receivedTexts.slice().reverse()
                boundsBehavior: Flickable.StopAtBounds

                delegate: Row {
                    id: sms
                    required property var modelData
                    spacing: 10

                    Image {
                        width: 46
                        height: 46
                        source: Lis.asset(sms.modelData.avatar)
                        smooth: true
                    }
                    Column {
                        spacing: 2
                        StyledText {
                            text: sms.modelData.from + "   " + Qt.formatDateTime(new Date(sms.modelData.at), "MM/dd  h:mmap").toLowerCase()
                            color: "#6a6156"
                            font.pixelSize: Appearance.fontSize.smaller
                        }
                        Rectangle {
                            width: Math.min(spread.width * 0.6, smsText.implicitWidth + 20)
                            height: smsText.implicitHeight + 14
                            color: "white"
                            border.width: 2
                            border.color: "#f39a24"

                            StyledText {
                                id: smsText
                                x: 10
                                y: 7
                                width: Math.min(spread.width * 0.6 - 20, implicitWidth)
                                wrapMode: Text.Wrap
                                text: sms.modelData.text
                                color: "#2e2a26"
                                font.pixelSize: Appearance.fontSize.normal
                            }
                        }
                    }
                }
            }
        }

        // --- objectives -------------------------------------------------------------

        Item {
            id: objectivesPage
            anchors.fill: parent
            anchors.leftMargin: parent.width * 0.06
            anchors.rightMargin: parent.width * 0.55
            anchors.topMargin: parent.height * 0.05
            visible: root.tab === "objectives"

            readonly property int today: Math.floor(Lis.today().getTime() / 86400000)

            Column {
                id: objectives
                width: parent.width
                spacing: 10

                StyledText {
                    text: qsTr("Objectives")
                    color: "#2e2a26"
                    font.pixelSize: Math.round(spread.height * 0.05)
                }

                Repeater {
                    model: 8

                    Row {
                        id: objective
                        required property int index
                        readonly property int day: objectivesPage.today - index
                        spacing: 10

                        StyledText {
                            text: objective.index === 0 ? "☐" : "☑"
                            color: "#2e2a26"
                            font.pixelSize: Appearance.fontSize.larger
                        }
                        Column {
                            StyledText {
                                text: Qt.formatDate(new Date(objective.day * 86400000), "MMMM d")
                                color: "#6a6156"
                                font.pixelSize: Appearance.fontSize.smaller
                            }
                            StyledText {
                                text: Lis.objectives[objective.day % Lis.objectives.length]
                                color: "#2e2a26"
                                font.pixelSize: Appearance.fontSize.larger
                                font.strikeout: objective.index > 0
                            }
                        }
                    }
                }
            }
        }

        // the right page of the objectives: the doe, and max
        Image {
            visible: root.tab === "objectives"
            anchors.right: parent.right
            anchors.rightMargin: parent.width * 0.08
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width * 0.3
            height: width * 478 / 474
            source: Lis.asset("sketch_max_rewind.png")
            smooth: true
            mipmap: true
            opacity: 0.85
        }

        // "back", on its taped strip in the corner, as the journal has it
        Rectangle {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: parent.width * 0.03
            anchors.bottomMargin: -height * 0.35
            width: back.implicitWidth + 40
            height: back.implicitHeight + 14
            rotation: -1.5
            color: "#f1e7c9"

            StyledText {
                id: back
                anchors.centerIn: parent
                text: qsTr("Back")
                color: "#2e2a26"
                font.pixelSize: Appearance.fontSize.huge
            }
            TapHandler {
                onTapped: root.closed()
            }
            HoverHandler {
                cursorShape: Qt.PointingHandCursor
            }
        }
    }
}
