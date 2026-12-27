pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// the journal's blue butterfly (life is strange theme), its wings beating:
// the drawing folds about its body and opens again. `flapping` keeps it going;
// `flutter()` beats a few times and settles.
Item {
    id: root

    property bool flapping: false
    /// a wingbeat, there and back, in ms
    property int beat: 260
    readonly property real wings: fold.xScale

    implicitWidth: 56
    implicitHeight: implicitWidth * 272 / 399

    function flutter() {
        burst.restart()
    }

    Image {
        anchors.fill: parent
        source: Lis.butterfly
        // at its own size, whatever it is shown at: every butterfly then
        // shares one picture, where a size of its own had each read again
        smooth: true
        mipmap: true
        transform: Scale {
            id: fold
            origin.x: root.width / 2
            origin.y: root.height / 2
        }
    }

    SequentialAnimation {
        running: root.flapping && root.visible
        loops: Animation.Infinite
        NumberAnimation { target: fold; property: "xScale"; to: 0.18; duration: root.beat / 2; easing.type: Easing.InOutSine }
        NumberAnimation { target: fold; property: "xScale"; to: 1; duration: root.beat / 2; easing.type: Easing.InOutSine }
        onStopped: fold.xScale = 1
    }

    SequentialAnimation {
        id: burst
        loops: 3
        NumberAnimation { target: fold; property: "xScale"; to: 0.2; duration: 150; easing.type: Easing.InOutSine }
        NumberAnimation { target: fold; property: "xScale"; to: 1; duration: 190; easing.type: Easing.InOutSine }
    }
}
