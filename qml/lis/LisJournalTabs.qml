pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Templates as T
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

    component Tab: T.AbstractButton {
        id: tab

        property string panel
        property string picture
        property string activePicture
        property string symbol
        property bool selected: root.panel === panel && !Lis.store.journalPlayer
        focusPolicy: Qt.TabFocus
        hoverEnabled: true
        Accessible.role: Accessible.PageTab
        Accessible.selected: selected

        // every tab the same size, the journal's own pictures and plain paper alike
        width: 58
        height: 42
        opacity: enabled ? 1 : 0.4
        scale: hovered || visualFocus ? 1.06 : 1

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
        }
        Rectangle {
            anchors.fill: parent
            visible: tab.visualFocus
            radius: 3
            color: "transparent"
            border.width: 2
            border.color: "#4fb3ff"
        }

        HoverHandler {
            cursorShape: tab.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        }
        Loader {
            anchors.fill: parent
            active: tab.hovered
            sourceComponent: StyledToolTip {
                visible: true
                text: tab.text
            }
        }
    }

    Tab {
        panel: ""
        text: qsTr("Artwork")
        picture: "tab_photos.png"
        activePicture: "tab_photos_active.png"
        onClicked: { Lis.store.journalPlayer = false; root.chosen("") }
    }
    Tab {
        panel: "lyrics"
        text: qsTr("Lyrics")
        picture: "tab_book.png"
        activePicture: "tab_book_active.png"
        enabled: root.lyricsAvailable
        onClicked: { Lis.store.journalPlayer = false; root.chosen("lyrics") }
    }
    Tab {
        panel: "queue"
        text: qsTr("Playing Next")
        picture: "tab_folder.png"
        activePicture: "tab_folder_active.png"
        onClicked: { Lis.store.journalPlayer = false; root.chosen("queue") }
    }
    Tab {
        panel: "sleep"
        text: qsTr("Sleep Timer")
        symbol: "bedtime"
        onClicked: { Lis.store.journalPlayer = false; root.chosen("sleep") }
    }
    Tab {
        panel: "audio"
        text: qsTr("Sound")
        symbol: "tune"
        onClicked: { Lis.store.journalPlayer = false; root.chosen("audio") }
    }
    Tab {
        panel: "journal"
        text: qsTr("Open journal")
        symbol: "auto_stories"
        selected: Lis.store.journalPlayer
        onClicked: Lis.store.journalPlayer = !Lis.store.journalPlayer
    }
}
