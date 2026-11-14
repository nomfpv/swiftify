pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// "to be continued..." (life is strange theme): when the queue has played to
// its end, the words every episode ends on, written across a darkening
// window, with the butterfly. a click, or a few seconds, and it is gone.
Item {
    id: root

    property real shown: 0
    property real written: 0

    visible: shown > 0.001

    function play() {
        end.restart()
    }

    SequentialAnimation {
        id: end
        PropertyAction { target: root; property: "written"; value: 0 }
        NumberAnimation { target: root; property: "shown"; to: 1; duration: 900; easing.type: Easing.InOutSine }
        NumberAnimation { target: root; property: "written"; to: 1; duration: 1600; easing.type: Easing.OutSine }
        PauseAnimation { duration: 3200 }
        NumberAnimation { target: root; property: "shown"; to: 0; duration: 1000; easing.type: Easing.InOutSine }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: {
            end.stop()
            fade.start()
        }
    }
    NumberAnimation { id: fade; target: root; property: "shown"; to: 0; duration: 400 }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0.02, 0.02, 0.03, 0.82 * root.shown)
    }

    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 60
        spacing: 18
        opacity: root.shown

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr("To be continued...")
            color: "white"
            font.pixelSize: Math.round(Appearance.fontSize.display * 1.4)
            // written left to right
            layer.enabled: root.written < 1
            layer.effect: ShaderEffect {
                property real reveal: root.written
                fragmentShader: "qrc:/shaders/lis_reveal.frag.qsb"
            }
        }

        LisButterfly {
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: 70
            opacity: root.written
            flapping: root.visible && Lis.ambient
            beat: 1200
        }
    }
}
