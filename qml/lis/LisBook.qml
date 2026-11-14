pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// the window as max's journal lying open on a desk (life is strange theme):
// its black cover round the edges, the pages stacked under the spread, the
// crease where they meet at `spine`, and the journal's tabs standing up from
// the top of the right-hand page.
Item {
    id: root

    /// where the pages meet, from the book's left edge
    property real spine: width / 2
    /// the room above the pages the tabs stand up into
    property real tabsHeight: 30

    readonly property color paper: Lis.dark ? "#1d1c1f" : "#f3ecdc"
    readonly property color paperEdge: Lis.dark ? "#121114" : "#d8cdb4"
    readonly property real pagesTop: tabsHeight

    // the shadow the book casts on the desk
    SoftShadow {
        y: root.pagesTop - 4
        width: parent.width
        height: parent.height - root.pagesTop + 4
        radius: 7
        blur: 22
        offset: Qt.vector2d(0, 8)
        color: Qt.rgba(0, 0, 0, 0.55)
    }

    // the cover, a little larger than the pages
    Rectangle {
        y: root.pagesTop - 4
        width: parent.width
        height: parent.height - root.pagesTop + 4
        radius: 7
        color: "#141210"
        border.width: 1
        border.color: "#2a2622"
    }

    // the pages under the spread, their edges showing at the foot
    Repeater {
        model: 3

        Rectangle {
            required property int index

            x: 5 + index
            y: root.pagesTop + 2
            width: root.width - 10 - 2 * index
            height: root.height - root.pagesTop - 5 - index * 1.5
            radius: 2
            color: Qt.darker(root.paperEdge, 1 + index * 0.04)
        }
    }

    // the spread itself: two pages of the journal's own paper
    Page {
        x: 5
        y: root.pagesTop
        width: root.spine - 5
        height: root.height - root.pagesTop - 9
        // the left-hand page of the scanned spread, past its rabbit
        clip: Qt.rect(260, 40, 420, 600)
        towardSpine: 1
    }
    Page {
        x: root.spine
        y: root.pagesTop
        width: root.width - root.spine - 5
        height: root.height - root.pagesTop - 9
        // the right-hand page, short of the note clipped to it
        clip: Qt.rect(690, 20, 520, 620)
        towardSpine: -1
    }

    // the crease: the paper falls away into the binding
    Rectangle {
        x: root.spine - width / 2
        y: root.pagesTop
        width: 70
        height: root.height - root.pagesTop - 9
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.38; color: Qt.rgba(0, 0, 0, Lis.dark ? 0.25 : 0.10) }
            GradientStop { position: 0.49; color: Qt.rgba(0, 0, 0, Lis.dark ? 0.55 : 0.30) }
            GradientStop { position: 0.5; color: Qt.rgba(0, 0, 0, Lis.dark ? 0.7 : 0.42) }
            GradientStop { position: 0.53; color: Qt.rgba(1, 1, 1, Lis.dark ? 0.03 : 0.25) }
            GradientStop { position: 0.62; color: Qt.rgba(0, 0, 0, Lis.dark ? 0.2 : 0.07) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    // the stitches down the binding
    Column {
        x: root.spine - 1
        y: root.pagesTop + 24
        spacing: 26
        Repeater {
            model: Math.max(0, Math.floor((root.height - root.pagesTop - 60) / 36))

            Rectangle {
                width: 2
                height: 10
                radius: 1
                color: Lis.dark ? "#4a4540" : "#9a8f7a"
                opacity: 0.6
            }
        }
    }

    // one page of the spread, the scan's paper darkening toward the spine
    // and its outer edge
    component Page: Item {
        id: page

        property rect clip
        /// 1 when the spine is on the right, -1 on the left
        property real towardSpine: 1

        Rectangle {
            anchors.fill: parent
            color: root.paper
        }
        Image {
            anchors.fill: parent
            visible: !Lis.dark
            source: Lis.asset("journal_spread.jpg")
            sourceClipRect: page.clip
            fillMode: Image.PreserveAspectCrop
            smooth: true
            opacity: 0.9
            asynchronous: true
        }
        // the light falls off over the curve of the page
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, page.towardSpine > 0 ? 0.08 : 0.0) }
                GradientStop { position: 0.06; color: "transparent" }
                GradientStop { position: 0.94; color: "transparent" }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, page.towardSpine > 0 ? 0.0 : 0.08) }
            }
        }
    }
}
