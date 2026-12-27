pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Templates as T
import Swiftify

// the journal's tabs standing up from the top of its right-hand page (life
// is strange theme), as the game's journal has them: the book for home, the
// folder for the playlists, the people for the stats, the photos and the
// texts for max's own journal. the open one is highlighter yellow and stands
// a little taller.
Row {
    id: root

    spacing: 6

    component Tab: T.AbstractButton {
        id: tab

        property string picture
        property string activePicture
        property bool selected: false
        focusPolicy: Qt.TabFocus
        hoverEnabled: true
        Accessible.role: Accessible.PageTab
        Accessible.selected: selected

        width: 62
        height: 34
        clip: true

        Image {
            id: art
            width: parent.width
            height: 44
            // the paper runs down behind the page's edge, so only its top shows
            y: tab.selected ? -2 : (tab.hovered || tab.visualFocus ? 1 : 5)
            source: Lis.asset(tab.selected && tab.activePicture.length > 0 ? tab.activePicture : tab.picture)
            fillMode: Image.Stretch
            smooth: true
            mipmap: true

            Behavior on y {
                NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
            }

            // a tab with no yellow of its own takes a stroke of highlighter
            Rectangle {
                anchors.fill: parent
                visible: tab.selected && tab.activePicture.length === 0
                color: Qt.alpha("#f5e23a", 0.55)
            }
        }

        Rectangle {
            anchors.fill: parent
            visible: tab.visualFocus
            color: "transparent"
            border.width: 2
            border.color: "#2a74bd"
        }
        HoverHandler {
            cursorShape: Qt.PointingHandCursor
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
        picture: "tab_book.png"
        activePicture: "tab_book_active.png"
        text: qsTr("Home")
        selected: Library.page === Library.Page.Home && !Lis.journalOpen
        onClicked: {
            Lis.journalOpen = false
            Library.showHome()
        }
    }
    Tab {
        picture: "tab_folder.png"
        activePicture: "tab_folder_active.png"
        text: qsTr("Playlists")
        selected: (Library.page === Library.Page.Playlists || Library.page === Library.Page.PinnedPlaylists
                   || Library.page === Library.Page.Playlist) && !Lis.journalOpen
        onClicked: {
            Lis.journalOpen = false
            Library.showPlaylists()
        }
    }
    Tab {
        picture: "tab_people.png"
        text: qsTr("Stats")
        selected: Library.page === Library.Page.Stats && !Lis.journalOpen
        onClicked: {
            Lis.journalOpen = false
            Library.showStats()
        }
    }
    Tab {
        picture: "tab_photos.png"
        activePicture: "tab_photos_active.png"
        text: qsTr("Optional photos")
        selected: Lis.journalOpen && Lis.journalTab === "photos"
        onClicked: Lis.openJournal("photos")
    }
    Tab {
        picture: "tab_sms.png"
        text: qsTr("Texts")
        selected: Lis.journalOpen && Lis.journalTab === "sms"
        onClicked: Lis.openJournal("sms")
    }
}
