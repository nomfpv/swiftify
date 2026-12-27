pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Templates as T
import Swiftify

// the immersive player's transport as the game's hud (life is strange theme):
// what can be done, written in white beside chalk arrows, the way the game
// labels what max can use; play in a chalk circle, and a circle sketched round
// whatever the pointer is on.
Row {
    id: root

    property real controlsOpacity: 1
    /// white over the game's world; pencil on the journal's page
    property color ink: "white"
    readonly property bool chalk: ink.hslLightness > 0.5

    spacing: 26
    opacity: controlsOpacity
    enabled: controlsOpacity > 0

    component Prompt: T.AbstractButton {
        id: prompt

        property int arrow: 0   // -1 points left, 1 points right, 0 none
        property bool toggled: false

        implicitWidth: line.implicitWidth + 24
        implicitHeight: 52
        opacity: enabled ? 1 : 0.4
        hoverEnabled: true
        focusPolicy: Qt.TabFocus
        Accessible.checkable: arrow === 0
        Accessible.checked: toggled

        Row {
            id: line
            anchors.centerIn: parent
            spacing: 6

            Image {
                anchors.verticalCenter: parent.verticalCenter
                visible: prompt.arrow < 0
                width: 20
                height: 20
                rotation: 180
                source: Lis.asset("chalk_arrow.png")
                smooth: true
                layer.enabled: !root.chalk
                layer.effect: MultiEffect { brightness: -0.85 }
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: prompt.text
                color: root.ink
                style: root.chalk ? Text.Raised : Text.Normal
                styleColor: Qt.rgba(0, 0, 0, 0.5)
                font.pixelSize: Appearance.fontSize.larger
                font.underline: prompt.toggled
            }
            Image {
                anchors.verticalCenter: parent.verticalCenter
                visible: prompt.arrow > 0
                width: 20
                height: 20
                source: Lis.asset("chalk_arrow.png")
                smooth: true
                layer.enabled: !root.chalk
                layer.effect: MultiEffect { brightness: -0.85 }
            }
        }

        LisSketchCircle {
            anchors.centerIn: parent
            width: parent.width + 10
            height: parent.height
            color: root.ink
            strokeWidth: 1.6
            // the keyboard's place is ringed as the pointer's is
            visible: (prompt.hovered || prompt.visualFocus) && prompt.enabled
            boiling: true
            seed: prompt.text.length * 13
        }

        HoverHandler {
            cursorShape: prompt.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        }
    }

    Prompt {
        anchors.verticalCenter: parent.verticalCenter
        text: qsTr("shuffle")
        toggled: Player.shuffle
        enabled: Player.hasSong
        onClicked: Player.toggleShuffle()
    }
    Prompt {
        anchors.verticalCenter: parent.verticalCenter
        text: qsTr("rewind")
        arrow: -1
        enabled: Player.canSkipBackward
        onClicked: Player.skipBackward()
    }

    // play, in its chalk circle
    T.AbstractButton {
        id: play
        anchors.verticalCenter: parent.verticalCenter
        // as wide as its word needs, in any language
        width: Math.max(76, playLabel.implicitWidth + 24)
        height: width
        enabled: Player.hasSong
        focusPolicy: Qt.TabFocus
        text: Player.playing ? qsTr("pause") : qsTr("play")
        onClicked: Player.togglePlayback()

        LisSketchCircle {
            anchors.fill: parent
            color: root.ink
            strokeWidth: play.visualFocus ? 3.4 : 2.2
            boiling: Player.playing
            seed: 21
        }
        StyledText {
            id: playLabel
            anchors.centerIn: parent
            text: play.text
            color: root.ink
            style: root.chalk ? Text.Raised : Text.Normal
            styleColor: Qt.rgba(0, 0, 0, 0.5)
            font.pixelSize: Appearance.fontSize.huge
        }
        HoverHandler {
            cursorShape: play.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        }
    }

    Prompt {
        anchors.verticalCenter: parent.verticalCenter
        text: qsTr("skip")
        arrow: 1
        enabled: Player.canSkipForward
        onClicked: Player.skipForward()
    }
    Prompt {
        anchors.verticalCenter: parent.verticalCenter
        text: Player.repeatMode === Player.RepeatMode.One ? qsTr("repeat one") : qsTr("repeat")
        toggled: Player.repeatMode !== Player.RepeatMode.Off
        enabled: Player.hasSong
        onClicked: Player.cycleRepeatMode()
    }
}
