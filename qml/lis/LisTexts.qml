pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// texts on max's phone (life is strange theme): now and then one of the people
// in her life texts, with their picture and words from the journal's phone
// pages, slid in at the top corner as the game's phone shows them. every
// text is kept in the journal's sms tab.
Item {
    id: root

    property var message: null
    property real shown: 0
    property var waiting: []
    /// the window shows; hidden, what arrives waits until it does again
    property bool onScreen: true
    onOnScreenChanged: next()

    implicitWidth: 340
    implicitHeight: card.height
    visible: shown > 0.001
    opacity: shown

    function next() {
        if (!onScreen || waiting.length === 0 || appear.running) {
            return
        }
        message = waiting[0]
        waiting = waiting.slice(1)
        appear.restart()
    }

    Connections {
        target: Lis
        function onTextReceived(received: var) {
            // after a while away, the last few: the rest are in the journal
            root.waiting = root.waiting.concat([received]).slice(-3)
            root.next()
        }
    }

    // every six to twelve minutes, someone texts
    Timer {
        running: Lis.effects && root.onScreen
        repeat: true
        interval: 360000 + Math.floor(Math.random() * 360000)
        onTriggered: {
            interval = 360000 + Math.floor(Math.random() * 360000)
            Lis.text(Lis.textFrom(""))
        }
    }

    SequentialAnimation {
        id: appear
        NumberAnimation { target: root; property: "shown"; to: 1; duration: 420; easing.type: Easing.OutCubic }
        PauseAnimation { duration: Math.min(9000, 4000 + (root.message ? root.message.text.length * 45 : 0)) }
        NumberAnimation { target: root; property: "shown"; to: 0; duration: 500; easing.type: Easing.InOutSine }
        ScriptAction { script: root.next() }
    }

    MouseArea {
        anchors.fill: card
        onClicked: {
            appear.stop()
            root.shown = 0
            root.next()
        }
    }

    Rectangle {
        id: card
        x: 24 * (1 - root.shown)
        width: root.width
        height: body.implicitHeight + 46
        radius: 6
        color: "#2a2b30"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.08)

        Rectangle {
            width: parent.width
            height: 26
            radius: 6
            color: "#f39a24"

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 6
                color: parent.color
            }
            StyledText {
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "SMS  ·  " + (root.message ? root.message.from : "")
                color: "white"
                font.pixelSize: Appearance.fontSize.small
            }
            StyledText {
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: root.message ? Qt.formatDateTime(new Date(root.message.at), "MM/dd  h:mmap").toLowerCase() : ""
                color: "white"
                font.pixelSize: Appearance.fontSize.smaller
            }
        }

        Row {
            id: body
            x: 12
            y: 36
            spacing: 10

            Image {
                width: 44
                height: 44
                source: root.message ? Lis.asset(root.message.avatar) : ""
                smooth: true
            }

            Rectangle {
                width: root.width - 44 - 34
                height: words.implicitHeight + 16
                color: "white"
                border.width: 2
                border.color: "#f39a24"

                StyledText {
                    id: words
                    x: 10
                    y: 8
                    width: parent.width - 20
                    text: root.message ? root.message.text : ""
                    wrapMode: Text.Wrap
                    color: "#2e2a26"
                    font.pixelSize: Appearance.fontSize.normal
                }
            }
        }
    }
}
