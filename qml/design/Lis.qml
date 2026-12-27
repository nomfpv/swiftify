pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import QtCore as QC
import Swiftify

// the life is strange theme: max's journal. what it switches on, the pictures
// it draws from (resources/lis, taken from the journal), max's handwriting and
// her lines. everything it changes asks `active` first, so every other theme
// stays as it was.
QtObject {
    id: root

    readonly property bool active: Settings.themeSource === "lifeisstrange"
    /// the black cover rather than the pages
    readonly property bool dark: Theme.dark
    /// the things that move of their own accord: butterflies, snow,
    /// the beam. reduced motion stills them
    readonly property bool ambient: active && !Settings.reduceMotion && !Settings.performanceMode
    /// the things that answer what the listener does: the rewind, the
    /// consequences, the episode card. only performance mode stills them
    readonly property bool effects: active && !Settings.performanceMode

    /// what the theme remembers between runs: the player's style, the photos
    /// found and the texts received
    readonly property QC.Settings store: QC.Settings {
        category: "lifeisstrange"
        // a demo keeps its own, so the photos it finds are not the listener's
        location: QC.StandardPaths.writableLocation(QC.StandardPaths.AppConfigLocation)
                  + (App.demo ? "/lifeisstrange-demo.ini" : "/lifeisstrange.ini")
        property bool journalPlayer: false
        property string journalPage: "lyrics"
        // each of the theme's effects, on or off (settings → life is strange)
        // off unless asked for; a new key, so the old default (on) is left behind
        property bool snowFall: false
        property bool storm: true
        property bool omens: true
        property bool butterflies: true
        property bool perch: true
        property bool rewindEffect: true
        property bool nosebleed: true
        property bool consequences: true
        property bool photos: true
        property bool textMessages: true
        property bool episodeCard: true
        property bool stickers: true
        property bool cameo: true
        property bool easterEggs: true
        property bool objectives: true
        property string found: "{}"
        property string texts: "[]"
        // the day each of the timed surprises last came, so that opening the
        // app again does not bring them back
        property string said: "{}"
        // the objectives done, by day, how far today's is, and the day the
        // first was handed out
        property string objectivesDone: "{}"
        property string objectiveProgress: "{}"
        property int objectivesSince: 0
    }

    // --- the day ------------------------------------------------------------------

    /// the day it is in max's journal, which moves on at midnight while the
    /// app stays open: what is bound to it follows
    property date day: today()
    readonly property int dayNumber: numberOf(day)
    readonly property Timer midnight: Timer {
        running: root.active
        interval: 60000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.checkDay()
    }
    function checkDay() {
        const now = today()
        if (numberOf(now) !== dayNumber) {
            day = now
        }
    }
    /// days since 1970 on the listener's own calendar, whatever the time zone
    function numberOf(date: date): int {
        return Math.round(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()) / 86400000)
    }
    function dateOf(number: int): date {
        const utc = new Date(number * 86400000)
        return new Date(utc.getUTCFullYear(), utc.getUTCMonth(), utc.getUTCDate())
    }
    /// true the first time it is asked for `key` on a day
    function firstToday(key: string): bool {
        const said = parsed(store.said, {})
        const number = numberOf(today())
        if (said[key] === number) {
            return false
        }
        said[key] = number
        store.said = JSON.stringify(said)
        return true
    }
    /// what is stored, or `fallback` for a file edited into nonsense
    function parsed(text: string, fallback: var): var {
        try {
            return JSON.parse(text) || fallback
        } catch (error) {
            return fallback
        }
    }

    // --- optional photos: the theme's easter eggs ---------------------------------

    /// every easter egg, as the journal's optional photos: what it is called,
    /// the picture once found, and a hint until then
    readonly property var eggs: [
        { id: "soundtrack", title: "Headphones On", image: "photo_max_selfie.png", hint: "Play a song from the game's soundtrack." },
        { id: "swarm", title: "Butterfly Effect", image: "photo_butterfly.png", hint: "Play a song with a butterfly in its name." },
        { id: "spiral", title: "Out of Time", image: "spiral.png", hint: "Play a song about time... or going back." },
        { id: "storm", title: "The Storm", image: "sketch_tornado.png", hint: "Some Fridays, and some songs, bring a storm." },
        { id: "snow", title: "Snow in October", image: "painting_clouds.png", hint: "It snows in October. Or when a song asks for it." },
        { id: "pirates", title: "Pirates of Arcadia Bay", image: "egg_pirates.jpg", hint: "Play a song about pirates, or the sea." },
        { id: "photographer", title: "Everyday Hero", image: "photo_wall.png", hint: "Take five photos in one go. (Like songs!)" },
        { id: "nosebleed", title: "Too Much Power", image: "splatter.png", hint: "Rewind again and again and again..." },
        { id: "toofar", title: "Smart Ass", image: "sketch_max_rewind.png", hint: "Try to go back before the very first song." },
        { id: "chloerewind", title: "Too Late to Rewind?", image: "sketch_max_chloe.png", hint: "Rewind a lot in one session." },
        { id: "truck", title: "Chloe's Truck", image: "avatar_chloe_young.png", hint: "Turn it all the way up." },
        { id: "mixtape", title: "Mixtape", image: "sticker_bus_ticket.png", hint: "Start a new playlist." },
        { id: "madmax", title: "Mad Max", image: "note_blue.png", hint: "Leave the music paused for a while." },
        { id: "catch", title: "Got It!", image: "butterfly.png", hint: "Catch a butterfly. Click it!" },
        { id: "doe", title: "The Doe", image: "ink_doe.png", hint: "Something watches from the edge of the full-screen player. Click it." },
        { id: "diner", title: "Breakfast at the Two Whales", image: "sticker_two_whales.png", hint: "Open Swiftify early in the morning." },
        { id: "latenight", title: "Up Late", image: "painting_lighthouse.png", hint: "Still awake after 11 pm?" },
        { id: "party", title: "End of the World Party", image: "egg_party.png", hint: "Thursday nights are Vortex Club nights." },
        { id: "birthday", title: "Happy 18th", image: "egg_birthday.jpg", hint: "Come back on the 21st." },
        { id: "moons", title: "Two Moons", image: "painting_forest.png", hint: "Look at the dark sky in the full-screen player." },
        { id: "eclipse", title: "Freak Eclipse", image: "postcard_oregon.png", hint: "Look at the bright sky in the full-screen player." },
        { id: "map", title: "Arcadia Bay", image: "egg_map.jpg", hint: "Search for the town." },
        { id: "searchchloe", title: "You Rang?", image: "avatar_chloe.png", hint: "Search for your best friend." },
        { id: "blackwell", title: "Blackwell Academy", image: "egg_brochure.png", hint: "Search for your school." },
        { id: "menu", title: "Two Whales Diner", image: "egg_menu.jpg", hint: "Search for the diner." },
        { id: "missing", title: "Have You Seen This Girl?", image: "egg_missing.jpg", hint: "Search for the girl on the posters." },
        { id: "hella", title: "Hella", image: "sticker_hey_girl.png", hint: "Type Chloe's favourite word. Anywhere." },
        { id: "maxine", title: "Never Maxine", image: "sticker_hello_max.png", hint: "Type your own name." },
        { id: "typerewind", title: "Rewind!", image: "sketch_max_rewind.png", hint: "Type what Max does best." },
        { id: "wowser", title: "Wowser", image: "sticker_camera.png", hint: "Type Max's favourite word." },
        { id: "chaos", title: "Chaos Theory", image: "episode3.jpg", hint: "Let chance decide." },
        { id: "groundhog", title: "Groundhog Day-ja Vue", image: "episode2.jpg", hint: "Do it again. And again." },
        { id: "continued", title: "To Be Continued...", image: "episode5.jpg", hint: "Listen until your queue runs out." }
    ]
    readonly property var found: parsed(store.found, {})
    readonly property int foundCount: Object.keys(found).length
    signal eggFound(var egg)
    /// max's journal is open over the window
    property bool journalOpen: false
    /// the journal's tab open: "photos", "sms" or "objectives"
    property string journalTab: "photos"
    /// opens max's journal at `tab`
    function openJournal(tab: string) {
        journalTab = tab
        journalOpen = true
    }
    /// max rewinds on request (a word typed), not because time went back
    signal rewindRequested()
    /// a word typed, as a demo's tour types it: "hella", "max" or "wowser"
    signal typed(string word)

    /// the day it is in max's journal: today, or for a demo the storm's own
    /// day, friday the 11th of october 2013, at today's time
    function today(): var {
        const now = new Date()
        if (App.demo) {
            now.setFullYear(2013, 9, 11)
        }
        return now
    }

    function egg(id: string): var {
        return eggs.find(item => item.id === id)
    }
    function isFound(id: string): bool {
        return found[id] !== undefined
    }
    /// marks an easter egg found; the first time, the hud says so
    function find(id: string) {
        if (!active || !store.easterEggs || isFound(id) || !egg(id)) {
            return
        }
        const next = Object.assign({}, found)
        next[id] = today().getTime()
        store.found = JSON.stringify(next)
        eggFound(egg(id))
    }

    // --- texts ----------------------------------------------------------------------

    signal textReceived(var message)
    readonly property var receivedTexts: parsed(store.texts, [])

    /// a text arrives on max's phone, and stays in the journal's sms tab
    function text(message: var) {
        if (!active || !message || !store.textMessages) {
            return
        }
        const stamped = Object.assign({ at: today().getTime() }, message)
        const history = receivedTexts.concat([stamped]).slice(-120)
        store.texts = JSON.stringify(history)
        textReceived(stamped)
    }
    /// one of `from`'s texts at random, or anyone's
    function textFrom(from: string): var {
        const pool = from.length > 0 ? texts.filter(item => item.from === from) : texts
        return pool[Math.floor(Math.random() * pool.length)]
    }

    // --- the world's moods ------------------------------------------------------------

    /// the storm is up: fridays (the storm's day), or a song that calls it
    property bool storm: false

    readonly property string base: "qrc:/qt/qml/Swiftify/resources/lis/"
    /// one of the journal's pictures, or none while another theme is on, so
    /// that the parts of the window that only this theme shows load nothing
    function asset(name: string): url {
        return active ? base + name : ""
    }

    // --- songs --------------------------------------------------------------------

    /// a song's title in lower case and whole words, a space either side of
    /// each: without who features on it or which remaster it is
    function titleWords(name: string): string {
        const title = name.toLowerCase().replace(/[(\[](feat|ft|with)\b[^)\]]*[)\]]/g, " ").replace(/\s[-–]\s.*$/, "")
        return " " + title.split(/[\s.,;:!?"“”„()\[\]\/&+*~…-]+/).filter(word => word.length > 0).join(" ") + " "
    }
    /// whether the title has one of `words` (or phrases) in it. only whole
    /// words count, and only the title: a train is not rain, and every song
    /// of frank ocean's is not about the sea
    function titleMentions(name: string, words: var): bool {
        const title = titleWords(name)
        return words.some(word => title.includes(" " + word + " "))
    }

    /// the soundtrack, the score, and the licensed songs the game is known for
    function isFromTheGame(song: var): bool {
        const album = (song.albumName || "").toLowerCase()
        const artist = (song.artists || "").toLowerCase()
        const title = (song.name || "").toLowerCase()
        if (album.includes("life is strange") || artist.includes("syd matters") || artist.includes("jonathan morali")) {
            return true
        }
        const songs = [["to all of you", "syd matters"], ["obstacles", "syd matters"], ["mt. washington", "local natives"],
                       ["spanish sahara", "foals"], ["crosses", "josé gonzález"], ["crosses", "jose gonzalez"],
                       ["lua", "bright eyes"], ["something good", "alt-j"], ["santa monica dream", "angus & julia stone"],
                       ["piano fire", "sparklehorse"], ["kids", "mgmt"], ["got to keep on", "the chemical brothers"],
                       ["the sun", "mogwai"], ["youth", "daughter"]]
        return songs.some(pair => title.startsWith(pair[0]) && artist.includes(pair[1]))
    }

    /// max's handwriting, as the journal and the game write it
    readonly property FontLoader hand: FontLoader {
        source: root.asset("HelvetiHand.ttf")
    }
    readonly property string handFamily: hand.status === FontLoader.Ready ? hand.name : "HelvetiHand"
    /// the handwriting runs small beside the interface face
    readonly property real fontScale: active ? 1.12 : 1

    /// the butterfly in ink, or in chalk on the black cover
    readonly property url butterfly: asset(dark ? "butterfly_chalk.png" : "butterfly.png")
    readonly property url doe: asset(dark ? "chalk_doe.png" : "ink_doe.png")

    /// what the journal has stuck in it, for the pages' stickers
    readonly property list<string> stickers: [
        "sticker_hello_max.png", "sticker_camera.png", "sticker_cafe.png", "sticker_stamp_seattle.png",
        "sticker_stamp_moose.png", "sticker_priority.png", "sticker_two_whales.png", "sticker_bus_ticket.png",
        "sticker_hey_girl.png", "sticker_save_our_bay.png", "sticker_thinking_of_you.png", "note_blue.png",
        "sticker_stamp_lighthouse.jpg", "sticker_stamp_monarch.jpg", "sticker_hello_journey.jpg",
        "sticker_i_love_seattle.jpg", "photo_butterfly.png", "photo_max_selfie.png", "butterfly.png",
        "spiral.png", "sketch_max_chloe.png", "photo_wall.png"
    ]

    /// arcadia bay as the journal paints it, behind the immersive player
    readonly property list<string> paintings: [
        "backdrop_lighthouse.jpg", "backdrop_doe.jpg", "backdrop_oregon.jpg", "backdrop_clouds.jpg",
        "backdrop_forest.jpg"
    ]

    readonly property var episodes: [
        { number: 1, title: "Chrysalis", image: "episode1.jpg" },
        { number: 2, title: "Out of Time", image: "episode2.jpg" },
        { number: 3, title: "Chaos Theory", image: "episode3.jpg" },
        { number: 4, title: "Dark Room", image: "episode4.jpg" },
        { number: 5, title: "Polarized", image: "episode5.jpg" }
    ]

    /// max's lines, and what her journal has written in it and on its stickers
    readonly property list<string> quotes: [
        "Wowser.", "Go Max!", "Hella cool.", "Totally not cool.", "I'm such a dork.",
        "Super Max to the rescue!", "Life is strange.", "Not all those who wander are lost.",
        "It's not the destination, it's the journey.", "Keep cool and take photos.", "Oh snap!",
        "Hello, enjoy the journey ♥", "Hey dear Diary, remember me?", "Busy Max. Busy. Busy.",
        "Must shoot. Must live.", "Chloe would totally love this one.", "Time to rewind.",
        "This is where it gets strange.", "Arcadia Bay, here I come.", "Hella hella.",
        "Max, never Maxine.", "Selfie time!", "I can't go back that far. Smart ass.",
        "So much to do... I wish I could slow down time.", "Blackwell RULES!",
        "Major Groundhog Day-ja vue.", "But must Vortex first. Party time!!!!!",
        "Should rekindle with Chloe too.", "We played hide and seek in waterfalls.",
        "Is that the power of friendship... or love?", "I believe you're about to find out, Max Caulfield.",
        "Dr. Maxstein, at your service.", "I need to rest my cape tonight.", "Don't forget to water Lisa.",
        "Super-Max, the Everyday Hero.", "It's good to have minions.", "Unchecked baggage.",
        "Don't throw me hard.", "I can rewind time. Wowser.", "Not all those who wander are lost... right?"
    ]

    /// texts from the people in max's phone, as the journal has them
    readonly property var texts: [
        { from: "Chloe", avatar: "avatar_chloe.png", text: "u there hippie" },
        { from: "Chloe", avatar: "avatar_chloe.png", text: "u there mad max" },
        { from: "Chloe", avatar: "avatar_chloe.png", text: "meet me at the diner in 40" },
        { from: "Chloe", avatar: "avatar_chloe.png", text: "two whales\nc u there" },
        { from: "Chloe", avatar: "avatar_chloe.png", text: "NO EMOJI!!!" },
        { from: "Chloe", avatar: "avatar_chloe.png", text: "you're a boss but NO EMOJI" },
        { from: "Chloe", avatar: "avatar_chloe.png", text: "get dat ass in gear NOW" },
        { from: "Chloe", avatar: "avatar_chloe.png", text: "xoxo\nand that was no emoji" },
        { from: "Chloe", avatar: "avatar_chloe.png", text: "is it too late to rewind" },
        { from: "Chloe", avatar: "avatar_chloe_young.png", text: "MAX IS BACK!" },
        { from: "Warren", avatar: "avatar_warren.png", text: "Do u want to meet for coffee after school?\nI need an excuse to not study." },
        { from: "Warren", avatar: "avatar_warren.png", text: "HEY MAD MAX. LETS BUST SHIT UP." },
        { from: "Warren", avatar: "avatar_warren.png", text: "I don't mind waiting out here forever.\nI love this parking lot." },
        { from: "Warren", avatar: "avatar_warren.png", text: "Earth to Max:\nYour white knight Warren here." },
        { from: "Warren", avatar: "avatar_warren.png", text: "Like time, my texts are infinite.\nPlus I have unlimited messaging." },
        { from: "Warren", avatar: "avatar_warren.png", text: "Hey gurrl! I'm in the Sci-Fi Lab. Now.\nI'm no Schrodinger's Kitty." },
        { from: "Warren", avatar: "avatar_warren.png", text: "Thanks for helping with my experiment, Dr. Maxstein." },
        { from: "Warren", avatar: "avatar_warren.png", text: "BTW, the drive-in is actually popular so I'm buying the tix now." },
        { from: "Warren", avatar: "avatar_warren.png", text: "Yo yo, where are you, Maxwell?" },
        { from: "Warren", avatar: "avatar_warren.png", text: "No worries about not GOING APE with me." },
        { from: "Kate", avatar: "avatar_kate.png", text: "Hey Max u around?\nDo you want to get tea later today?" },
        { from: "Kate", avatar: "avatar_kate.png", text: "I love that you bring out the rebel in me!" },
        { from: "Kate", avatar: "avatar_kate.png", text: "Thank you so much for coming by Max. You lifted my heart!" },
        { from: "Joyce", avatar: "avatar_joyce.png", text: "Max, have you seen Chloe?\nShe is not here and she won't answer her phone." },
        { from: "Mom", avatar: "avatar_mom.png", text: "HAPPY BIRTHDAY MAXINE! We can't believe it's been 18 whole years since you were brought to us! XO" },
        { from: "Mom", avatar: "avatar_mom.png", text: "Oh I'm sorry sweetie. Get another.\n(about Lisa the plant)" },
        { from: "Mom", avatar: "avatar_mom.png", text: "Maybe it's time to go digital." },
        { from: "Dad", avatar: "avatar_dad.png", text: "You're an adult now but you're still our little girl.\nCheck your account. Don't blow it all at once." },
        { from: "Dad", avatar: "avatar_dad.png", text: "I'm just being a dad." },
        { from: "Juliet", avatar: "avatar_juliet.png", text: "Okay, but you can't keep secrets from ace reporter Juliet Watson!" },
        { from: "Daniel", avatar: "avatar_daniel.png", text: "Max, thanks for kicking my ass to the party.\nSo remind me to always take your advice." },
        { from: "Courtney", avatar: "avatar_courtney.png", text: "HEY GIRLFRIEND. LET ME KNOW WHEN YOU WANT TO COME BY MY ROOM AND I'LL GIVE YOU A FASHION MAKEOVER." },
        { from: "Alyssa", avatar: "avatar_alyssa.png", text: "OMG. I was so not aiming at you. I SWEAR." }
    ]

    /// what chloe texts when something breaks, above what broke
    readonly property list<string> chloeOnErrors: [
        "max??? hello???", "is it too late to rewind", "not cool, hippie", "u r EVIL",
        "answer now or I freak", "ugh. hella broken."
    ]

    // --- objectives -----------------------------------------------------------------

    /// the game's objectives, as the yellow sticky note in the journal has
    /// them, one a day, each with something in the app that does it: `on` is
    /// what has to happen (LisObjectives), `count` how many times
    readonly property var objectives: [
        { text: "Water Lisa, my plant.", hint: "Play five songs.", on: "song", count: 5 },
        { text: "Fix what went wrong.", hint: "Rewind three times.", on: "rewind", count: 3 },
        { text: "Meet Chloe at the Two Whales.", hint: "Search for the diner.", on: "diner", count: 1 },
        { text: "Take a photo for the Everyday Heroes contest.", hint: "Like a song.", on: "photo", count: 1 },
        { text: "Return Kate's book.", hint: "Read a song's lyrics.", on: "lyrics", count: 1 },
        { text: "Find a song for Chloe's truck.", hint: "Add a song to a playlist.", on: "playlist", count: 1 },
        { text: "Get to the lighthouse.", hint: "Open the full-screen player.", on: "immersive", count: 1 },
        { text: "Test Warren's chaos theory.", hint: "Turn shuffle on.", on: "shuffle", count: 1 },
        { text: "Survive the Vortex Club party.", hint: "Play ten songs.", on: "song", count: 10 },
        { text: "Find the blue butterfly.", hint: "Click one as it flies by.", on: "butterfly", count: 1 },
        { text: "Headphones on, world off.", hint: "Play a song from the game.", on: "soundtrack", count: 1 },
        { text: "Relive this moment.", hint: "Turn repeat on.", on: "repeat", count: 1 }
    ]
    function objectiveOf(number: int): var {
        return objectives[number % objectives.length]
    }
    readonly property var objective: objectiveOf(dayNumber)
    readonly property var objectivesDone: parsed(store.objectivesDone, {})
    readonly property int objectivesDoneCount: Object.keys(objectivesDone).length
    readonly property bool objectiveDone: isObjectiveDone(dayNumber)
    /// how many times today's has happened so far
    readonly property int objectiveCount: {
        const progress = parsed(store.objectiveProgress, {})
        return progress.day === dayNumber ? progress.count : 0
    }
    signal objectiveCompleted(var objective)
    function isObjectiveDone(number: int): bool {
        return objectivesDone[number] !== undefined
    }
    /// something an objective may be waiting for happened
    function progress(event: string) {
        if (!active || !store.objectives) {
            return
        }
        checkDay()
        if (objectiveDone || objective.on !== event) {
            return
        }
        const count = objectiveCount + 1
        store.objectiveProgress = JSON.stringify({ day: dayNumber, count: count })
        if (count >= objective.count) {
            const next = Object.assign({}, objectivesDone)
            next[dayNumber] = today().getTime()
            store.objectivesDone = JSON.stringify(next)
            objectiveCompleted(objective)
        }
    }

    /// starts the optional photos and the objectives over, and forgets the texts
    function resetJournal() {
        store.found = "{}"
        store.texts = "[]"
        store.said = "{}"
        store.objectivesDone = "{}"
        store.objectiveProgress = "{}"
        store.objectivesSince = dayNumber
    }

    property int quoteIndex: 0
    readonly property string quote: quotes[quoteIndex % quotes.length]

    /// moves on to another of her lines and says it
    function nextQuote(): string {
        quoteIndex = (quoteIndex + 1 + Math.floor(Math.random() * (quotes.length - 1))) % quotes.length
        return quote
    }

    /// a string to a 32-bit seed (fnv-1a), so the same name always lands the
    /// same way
    function seedOf(text: string): real {
        let hash = 2166136261
        for (let index = 0; index < text.length; ++index) {
            hash ^= text.charCodeAt(index)
            hash = Math.imul(hash, 16777619)
        }
        return hash >>> 0
    }

    /// a lean of up to `spread` degrees either way, the same for the same key
    function tilt(key: string, spread: real): real {
        return ((seedOf(key) % 1000) / 1000 - 0.5) * 2 * spread
    }

    /// one of `list`, the same for the same key
    function pick(list: var, key: string): var {
        return list[seedOf(key) % list.length]
    }
}
