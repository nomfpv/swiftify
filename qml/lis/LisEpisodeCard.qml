pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// the episode card (life is strange theme): as the app opens, or the theme is
// chosen, one of the five episodes' photos taped to a page of the journal,
// its number and name written beside it, and the butterfly. it holds a
// moment and fades; a click lets it go at once.
Item {
    id: root

    property var episode: Lis.episodes[0]
    property real shown: 0

    visible: shown > 0.001
    opacity: shown

    function play() {
        if (!Lis.effects || !Lis.store.episodeCard) {
            return
        }
        // the game's week: monday is episode 1, friday the storm of episode 5
        const weekday = Lis.today().getDay()
        episode = weekday >= 1 && weekday <= 5 ? Lis.episodes[weekday - 1]
                                               : Lis.episodes[Math.floor(Math.random() * Lis.episodes.length)]
        card.restart()
    }

    Component.onCompleted: if (Lis.active) play()
    Connections {
        target: Lis
        function onActiveChanged() {
            if (Lis.active) root.play()
        }
    }

    SequentialAnimation {
        id: card
        PropertyAction { target: root; property: "shown"; value: 1 }
        PropertyAction { target: photo; property: "opacity"; value: 0 }
        PropertyAction { target: words; property: "reveal"; value: 0 }
        NumberAnimation { target: photo; property: "opacity"; to: 1; duration: 600; easing.type: Easing.OutCubic }
        NumberAnimation { target: words; property: "reveal"; to: 1; duration: 900; easing.type: Easing.OutSine }
        PauseAnimation { duration: 1700 }
        NumberAnimation { target: root; property: "shown"; to: 0; duration: 700; easing.type: Easing.InOutSine }
    }

    // swallows the pointer while it shows; a click lets it go
    MouseArea {
        anchors.fill: parent
        onClicked: {
            card.stop()
            fade.start()
        }
    }
    NumberAnimation { id: fade; target: root; property: "shown"; to: 0; duration: 300 }

    Image {
        anchors.fill: parent
        source: Lis.asset("parchment.jpg")
        fillMode: Image.PreserveAspectCrop
    }

    Rectangle {
        anchors.fill: parent
        color: Lis.dark ? Qt.rgba(0.04, 0.04, 0.05, 0.22) : "transparent"
    }

    Item {
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.86, 900)
        height: Math.min(parent.height * 0.6, 420)

        Item {
            id: photo
            width: parent.width * 0.52
            height: width * 214 / 360
            anchors.verticalCenter: parent.verticalCenter
            rotation: -3

            SoftShadow {
                anchors.fill: parent
                radius: 2
                blur: 16
                offset: Qt.vector2d(0, 6)
                color: Qt.rgba(0, 0, 0, 0.35)
            }

            Image {
                anchors.fill: parent
                source: Lis.asset(root.episode.image)
                fillMode: Image.PreserveAspectCrop
                smooth: true
                mipmap: true
            }

            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                y: -height * 0.5
                width: parent.width * 0.35
                height: width * 0.19
                rotation: 4
                source: Lis.asset("tape.png")
                smooth: true
            }
        }

        Column {
            id: words

            property real reveal: 0

            anchors.left: photo.right
            anchors.leftMargin: parent.width * 0.06
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            opacity: reveal
            transform: Translate { x: 24 * (1 - words.reveal) }

            StyledText {
                text: qsTr("Episode %1").arg(root.episode.number)
                color: "#2e2a26"
                font.pixelSize: Math.round(Appearance.fontSize.display * 1.1)
            }

            StyledText {
                width: parent.width
                text: root.episode.title
                wrapMode: Text.Wrap
                color: "#2e2a26"
                font.pixelSize: Math.round(Appearance.fontSize.display * 1.6)
            }

            LisButterfly {
                implicitWidth: 70
                flapping: root.visible && Lis.ambient
                beat: 1100
            }
        }
    }
}
