pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// the journal's tabs (life is strange theme), for the immersive player's
// panels: the photos tab for the artwork, the book for lyrics, the folder for
// the queue, and paper tabs for the sleep timer and sound, the chosen one in
// highlighter yellow. the last tab turns the player into the open journal.
Row {
    id: root

    /// the panel chosen, as the immersive player names them
    property string panel
    property bool lyricsAvailable: true
    signal chosen(string panel)

    spacing: 4

    component Tab: Item {
        id: tab

        property string panel
        property string picture
        property string activePicture
        property string symbol
        property string label
        property bool selected: root.panel === panel && !Lis.store.journalPlayer
        property bool available: true
        signal clicked()

        // every tab the same size, the journal's own pictures and plain paper alike
        width: 58
        height: 42
        opacity: available ? 1 : 0.4
        scale: hover.hovered ? 1.06 : 1

        Behavior on scale {
            NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
        }

        Image {
            anchors.fill: parent
            visible: tab.picture.length > 0
            source: tab.picture.length > 0 ? Lis.asset(tab.selected && tab.activePicture.length > 0 ? tab.activePicture : tab.picture) : ""
            fillMode: Image.Stretch
            smooth: true
            mipmap: true
        }

        // a tab of plain paper, for what the journal has no tab for
        Rectangle {
            anchors.fill: parent
            visible: tab.picture.length === 0
            radius: 3
            antialiasing: true
            color: tab.selected ? "#f5e23a" : "#ece6d6"

            MaterialSymbol {
                anchors.centerIn: parent
                visible: tab.symbol.length > 0
                text: tab.symbol
                iconSize: 20
                color: "#2e2a26"
            }
            StyledText {
                id: words
                anchors.centerIn: parent
                visible: tab.label.length > 0
                text: tab.label
                color: "#2e2a26"
                font.pixelSize: Appearance.fontSize.normal
            }
        }

        HoverHandler {
            id: hover
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            enabled: tab.available
            onTapped: tab.clicked()
        }
    }

    Tab {
        panel: ""
        picture: "tab_photos.png"
        activePicture: "tab_photos_active.png"
        onClicked: { Lis.store.journalPlayer = false; root.chosen("") }
    }
    Tab {
        panel: "lyrics"
        picture: "tab_book.png"
        activePicture: "tab_book_active.png"
        available: root.lyricsAvailable
        onClicked: { Lis.store.journalPlayer = false; root.chosen("lyrics") }
    }
    Tab {
        panel: "queue"
        picture: "tab_folder.png"
        activePicture: "tab_folder_active.png"
        onClicked: { Lis.store.journalPlayer = false; root.chosen("queue") }
    }
    Tab {
        panel: "sleep"
        symbol: "bedtime"
        onClicked: { Lis.store.journalPlayer = false; root.chosen("sleep") }
    }
    Tab {
        panel: "audio"
        symbol: "tune"
        onClicked: { Lis.store.journalPlayer = false; root.chosen("audio") }
    }
    Tab {
        panel: "journal"
        symbol: "auto_stories"
        selected: Lis.store.journalPlayer
        onClicked: Lis.store.journalPlayer = !Lis.store.journalPlayer
    }
}
