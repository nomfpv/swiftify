pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// while the music is paused (life is strange theme), the butterfly comes to
// rest on the edge of what this sits in, opening and closing its wings now
// and then, and flies off again when the music does.
LisButterfly {
    id: root

    readonly property bool resting: Lis.ambient && Lis.store.perch && Player.hasSong && !Player.playing

    implicitWidth: 38
    rotation: 18
    opacity: resting ? 1 : 0
    visible: opacity > 0.01
    scale: resting ? 1 : 0.4
    transformOrigin: Item.Bottom

    Behavior on opacity {
        NumberAnimation { duration: 900; easing.type: Easing.InOutSine }
    }
    Behavior on scale {
        NumberAnimation { duration: 900; easing.type: Easing.OutBack }
    }

    Timer {
        running: root.resting
        repeat: true
        interval: 3200
        onTriggered: {
            interval = 2200 + Math.floor(Math.random() * 3500)
            root.flutter()
        }
    }
}
