pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// blue butterflies crossing the window (life is strange theme): one sets off
// when a song starts, and others now and then, each on a wandering curve from
// one side to the other, beating its wings, its head the way it goes. reduced
// motion keeps them away.
Item {
    id: root

    /// how many may be in the air at once
    property int maximum: 3
    property int flying: 0

    /// a whole cloud of them, one setting off just after another
    property int waiting: 0
    function swarm(count: int) {
        waiting = Math.min(24, waiting + count)
    }
    Timer {
        running: root.waiting > 0
        interval: 110
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            --root.waiting
            root.launch(true)
        }
    }

    /// clicked: it darts off, and max wants its photo
    property int caught: 0
    function catchOne(flight: Item) {
        ++caught
        UiState.showCatchphrase(qsTr("The butterfly... I need a photo of it."))
        Lis.find("catch")
        Lis.progress("butterfly")
    }

    function launch(forced: bool) {
        if (!Lis.ambient || !Lis.store.butterflies || (!forced && flying >= maximum) || width < 200 || height < 200) {
            return
        }
        const leftward = Math.random() < 0.5
        const startX = leftward ? width + 60 : -60
        const endX = leftward ? -60 : width + 60
        const startY = height * (0.2 + 0.6 * Math.random())
        const endY = height * (0.1 + 0.7 * Math.random())
        const flight = flightComponent.createObject(root, {
            startX: startX, startY: startY, endX: endX, endY: endY,
            bendOne: Qt.point(width * (0.2 + 0.25 * Math.random()), height * Math.random()),
            bendTwo: Qt.point(width * (0.55 + 0.25 * Math.random()), height * Math.random()),
            size: 34 + 26 * Math.random(),
            duration: 6500 + 4000 * Math.random()
        })
        if (flight) {
            ++flying
        }
    }

    Connections {
        target: Player
        enabled: Lis.ambient
        function onCurrentSongChanged() {
            root.launch(false)
        }
    }

    // and now and then, on its own
    Timer {
        running: Lis.ambient && root.visible
        repeat: true
        interval: 25000 + Math.floor(Math.random() * 45000)
        onTriggered: {
            interval = 25000 + Math.floor(Math.random() * 45000)
            root.launch(false)
        }
    }

    Component {
        id: flightComponent

        Item {
            id: flight

            property real startX
            property real startY
            property real endX
            property real endY
            property point bendOne
            property point bendTwo
            property real size: 44
            property int duration: 8000

            width: size
            height: size
            x: startX
            y: startY

            LisButterfly {
                anchors.centerIn: parent
                implicitWidth: flight.size
                flapping: true
                beat: 230 + Math.floor(Math.random() * 80)
            }

            // a click and it darts away, up and out of the window
            TapHandler {
                onTapped: {
                    if (!flight.dashed) {
                        flight.dashed = true
                        route.stop()
                        flee.start()
                        root.catchOne(flight)
                    }
                }
            }
            ParallelAnimation {
                id: flee
                NumberAnimation { target: flight; property: "y"; to: -120; duration: 700; easing.type: Easing.InQuad }
                NumberAnimation { target: flight; property: "x"; to: flight.x + (Math.random() < 0.5 ? -160 : 160); duration: 700 }
                NumberAnimation { target: flight; property: "rotation"; to: 0; duration: 200 }
                onFinished: {
                    --root.flying
                    flight.destroy()
                }
            }
            HoverHandler {
                cursorShape: Qt.PointingHandCursor
            }
            property bool dashed: false

            PathAnimation {
                id: route
                running: true
                target: flight
                duration: flight.duration
                anchorPoint: Qt.point(flight.width / 2, flight.height / 2)
                orientation: PathAnimation.TopFirst
                orientationEntryDuration: 400
                easing.type: Easing.InOutSine
                path: Path {
                    startX: flight.startX
                    startY: flight.startY
                    PathCubic {
                        x: flight.endX
                        y: flight.endY
                        control1X: flight.bendOne.x
                        control1Y: flight.bendOne.y
                        control2X: flight.bendTwo.x
                        control2Y: flight.bendTwo.y
                    }
                }
                onFinished: {
                    --root.flying
                    flight.destroy()
                }
            }
        }
    }
}
