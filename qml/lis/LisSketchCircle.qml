pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import Swiftify

// a circle drawn by hand (life is strange theme), as the game rings what can
// be used: two loose strokes that overshoot where they meet. `boiling` redraws
// it a few times a second, a line never quite still.
Shape {
    id: root

    property color color: Appearance.colors.onSurface
    property real strokeWidth: 1.8
    /// how far the stroke strays from a true circle, in points
    property real wobble: 1.6
    property bool boiling: false
    property int seed: 7

    preferredRendererType: Shape.CurveRenderer
    antialiasing: true

    // mulberry32, so a seed always draws the same circle
    function random(state: int): var {
        let s = state >>> 0
        return () => {
            s = (s + 0x6d2b79f5) >>> 0
            let t = s
            t = Math.imul(t ^ (t >>> 15), t | 1)
            t ^= t + Math.imul(t ^ (t >>> 7), t | 61)
            return ((t ^ (t >>> 14)) >>> 0) / 4294967296
        }
    }

    /// one loose loop round the middle, from `start` round past where it began
    function stroke(next: var, start: real, sweep: real, shrink: real): var {
        const points = []
        const steps = 48
        const cx = width / 2
        const cy = height / 2
        const rx = width / 2 - strokeWidth - shrink
        const ry = height / 2 - strokeWidth - shrink
        const drift = (next() - 0.5) * wobble * 2
        for (let i = 0; i <= steps; ++i) {
            const angle = start + sweep * i / steps
            const stray = (next() - 0.5) * wobble + drift * i / steps
            points.push(Qt.point(cx + (rx + stray) * Math.cos(angle), cy + (ry + stray) * Math.sin(angle)))
        }
        return points
    }

    property int frame: 0
    readonly property var strokes: {
        const next = random(seed * 977 + frame * 131 + Math.round(width) * 7)
        const start = -Math.PI * (0.55 + 0.2 * next())
        return [stroke(next, start, Math.PI * 2.18, 0), stroke(next, start + 0.5, Math.PI * 1.6, 1.2)]
    }

    Timer {
        running: root.boiling && root.visible && Lis.ambient
        repeat: true
        interval: 160
        onTriggered: root.frame = (root.frame + 1) % 6
    }

    ShapePath {
        strokeColor: root.color
        strokeWidth: root.strokeWidth
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        PathPolyline { path: root.strokes[0] }
    }
    ShapePath {
        strokeColor: Qt.alpha(root.color, 0.55)
        strokeWidth: root.strokeWidth * 0.7
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        PathPolyline { path: root.strokes[1] }
    }
}
