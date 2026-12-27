/*
 * Swiftify, a spotify player for desktop
 * Copyright (C) 2026  shred0s
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

#include "FakeCore.h"
#include "ViewRig.h"

#include "app/Fonts.h"
#include "spotify/OAuthFlow.h"

#include <QDir>
#include <QFile>
#include <QQmlExpression>
#include <QRegularExpression>
#include <QStandardPaths>

using namespace swiftify;
using swiftify::testing::ViewRig;

/// the life is strange theme: what sets its surprises off, its objectives,
/// and that it draws without a warning. LIS_SHOTS=<folder> keeps the frames.
class LisTest : public QObject {
    Q_OBJECT

    static QVariant eval(ViewRig &rig, const QString &expression)
    {
        QQmlComponent probe(&rig.engine);
        probe.setData("import QtQuick\nimport Swiftify\nQtObject { function run() { return (" + expression.toUtf8() + ") } }", QUrl());
        std::unique_ptr<QObject> object(probe.create());
        QVariant result;
        if (!object || !QMetaObject::invokeMethod(object.get(), "run", Q_RETURN_ARG(QVariant, result))) {
            qWarning().noquote() << "could not run" << expression << probe.errorString();
        }
        return result;
    }

    static void fresh(ViewRig &rig, const QString &mode = QStringLiteral("light"))
    {
        rig.settings.setThemeSource(QStringLiteral("lifeisstrange"));
        rig.settings.setThemeMode(mode);
        eval(rig, QStringLiteral("Lis.resetJournal()"));
        eval(rig, QStringLiteral("Lis.store.journalPlayer = false"));
    }

    static void keep(const QImage &frame, const QString &name)
    {
        if (const QString folder = qEnvironmentVariable("LIS_SHOTS"); !folder.isEmpty()) {
            QDir().mkpath(folder);
            frame.save(folder + QLatin1Char('/') + name + QStringLiteral(".png"));
        }
    }

    static int countOf(const QQuickItem *item, const char *type)
    {
        int count = QByteArray(item->metaObject()->className()).startsWith(type) ? 1 : 0;
        for (const QQuickItem *child : item->childItems()) {
            count += countOf(child, type);
        }
        return count;
    }

private slots:
    void initTestCase()
    {
        // what the theme remembers goes to a test's folder, not the listener's
        QStandardPaths::setTestModeEnabled(true);
        fonts::loadInterfaceFont();
        fonts::loadIconFont();
        qputenv("QT_MAX_CACHED_GLYPH_SIZE", "512");
    }

    void init()
    {
        // the immersive player's cover size loops once as it opens in a
        // window, under every theme: upstream's, and it settles at once
        QTest::failOnWarning(QRegularExpression(QStringLiteral(
            "^(?!(Populating font family aliases|.*QWaylandTextInputv3|.*Binding loop detected for property \"artworkSize\")).*")));
    }

    void onlyWholeWordsOfTheTitleCount_data()
    {
        QTest::addColumn<QString>("title");
        QTest::addColumn<QString>("words");
        QTest::addColumn<bool>("mentioned");
        QTest::newRow("a word") << "Purple Rain" << "rain" << true;
        QTest::newRow("in brackets") << "Riders on the Storm (Live)" << "storm" << true;
        QTest::newRow("a phrase") << "I Wanna Go Back Home" << "go back" << true;
        QTest::newRow("umlauts") << QStringLiteral("Zurück, bitte!") << QStringLiteral("zurück") << true;
        QTest::newRow("part of a word") << "Brain Damage" << "rain" << false;
        QTest::newRow("a season is no sea") << "Seasons (Waiting on You)" << "sea" << false;
        QTest::newRow("who features") << "Nights (feat. Ocean Rain)" << "rain" << false;
        QTest::newRow("which remaster") << "Clair de Lune - Rain Version" << "rain" << false;
    }
    void onlyWholeWordsOfTheTitleCount()
    {
        QFETCH(QString, title);
        QFETCH(QString, words);
        QFETCH(bool, mentioned);
        ViewRig rig;
        QCOMPARE(eval(rig, QStringLiteral("Lis.titleMentions(\"%1\", [\"%2\"])").arg(title, words)).toBool(), mentioned);
    }

    void picturesLoadOnlyForTheTheme()
    {
        ViewRig rig;
        rig.playSomething();
        rig.settings.setThemeSource(QStringLiteral("spotify"));
        QCOMPARE(eval(rig, QStringLiteral("Lis.asset(\"tape.png\")")).toUrl(), QUrl());
        const auto bar = rig.show(QStringLiteral("PlayerBar"));
        QVERIFY(bar);
        QCOMPARE(countOf(bar.get(), "LisSketchCircle"), 0);
        QCOMPARE(countOf(bar.get(), "LisButterfly"), 0);
        fresh(rig);
        ViewRig::settle();
        QVERIFY(countOf(bar.get(), "LisSketchCircle") > 0);
        QVERIFY(countOf(bar.get(), "LisButterfly") > 0);
    }

    void everyPictureExists()
    {
        ViewRig rig;
        fresh(rig);
        const QStringList names = eval(rig, QStringLiteral("[].concat(Lis.eggs.map(egg => egg.image), Lis.texts.map(text => text.avatar),"
                                                           " Lis.episodes.map(episode => episode.image), Array.from(Lis.stickers),"
                                                           " Array.from(Lis.paintings))")).value<QJSValue>().toVariant().toStringList();
        QVERIFY(names.size() > 80);
        for (const QString &name : names) {
            QVERIFY2(QFile::exists(QStringLiteral(":/qt/qml/Swiftify/resources/lis/") + name), qPrintable(name));
        }
    }

    void anObjectiveIsDoneOnceWhatItAsksHappened()
    {
        ViewRig rig;
        fresh(rig);
        const QString event = eval(rig, QStringLiteral("Lis.objective.on")).toString();
        const int count = eval(rig, QStringLiteral("Lis.objective.count")).toInt();
        QVERIFY(count > 0);
        eval(rig, QStringLiteral("Lis.progress(\"nothing\")"));
        QCOMPARE(eval(rig, QStringLiteral("Lis.objectiveCount")).toInt(), 0);
        for (int index = 0; index < count; ++index) {
            QVERIFY(!eval(rig, QStringLiteral("Lis.objectiveDone")).toBool());
            eval(rig, QStringLiteral("Lis.progress(\"%1\")").arg(event));
        }
        QVERIFY(eval(rig, QStringLiteral("Lis.objectiveDone")).toBool());
        eval(rig, QStringLiteral("Lis.progress(\"%1\")").arg(event));
        QCOMPARE(eval(rig, QStringLiteral("Lis.objectivesDoneCount")).toInt(), 1);
    }

    void theDayMovesOnAtMidnight()
    {
        ViewRig rig;
        fresh(rig);
        const int today = eval(rig, QStringLiteral("Lis.dayNumber")).toInt();
        QCOMPARE(today, int(QDate::currentDate().toJulianDay() - QDate(1970, 1, 1).toJulianDay()));
        eval(rig, QStringLiteral("Lis.day = Lis.dateOf(Lis.dayNumber - 1)"));
        QCOMPARE(eval(rig, QStringLiteral("Lis.dayNumber")).toInt(), today - 1);
        eval(rig, QStringLiteral("Lis.checkDay()"));
        QCOMPARE(eval(rig, QStringLiteral("Lis.dayNumber")).toInt(), today);
        // the timed surprises: once a day, across runs
        QVERIFY(eval(rig, QStringLiteral("Lis.firstToday(\"diner\")")).toBool());
        QVERIFY(!eval(rig, QStringLiteral("Lis.firstToday(\"diner\")")).toBool());
    }

    void aBrokenStoreIsAnEmptyOne()
    {
        ViewRig rig;
        fresh(rig);
        eval(rig, QStringLiteral("Lis.store.found = \"{nonsense\""));
        QCOMPARE(eval(rig, QStringLiteral("Lis.foundCount")).toInt(), 0);
        eval(rig, QStringLiteral("Lis.resetJournal()"));
    }

    void switchedOffTheEasterEggsStayAway()
    {
        ViewRig rig;
        fresh(rig);
        eval(rig, QStringLiteral("Lis.store.easterEggs = false"));
        const auto eggs = rig.show(QStringLiteral("LisEasterEggs"));
        QVERIFY(eggs);
        QVERIFY(!eggs->property("eggs").toBool());
        rig.library.setSearchQuery(QStringLiteral("chloe"));
        ViewRig::settle();
        QCOMPARE(eval(rig, QStringLiteral("Lis.receivedTexts.length")).toInt(), 0);
        eval(rig, QStringLiteral("Lis.store.easterEggs = true"));
        QVERIFY(eggs->property("eggs").toBool());
        rig.library.setSearchQuery(QStringLiteral("chloe "));
        ViewRig::settle();
        QCOMPARE(eval(rig, QStringLiteral("Lis.receivedTexts.length")).toInt(), 1);
        rig.library.setSearchQuery({});
    }

    /// the whole window, its book, sidebar, page and player, as it is in the
    /// app: every page of it draws without a warning. on a real screen
    /// (QT_QPA_PLATFORM=windows) with LIS_SHOTS set these are the readme's
    /// pictures, taken beside the desktop rather than on it.
    void theWholeWindowDraws()
    {
        ViewRig rig;
        rig.settings.setTrayIcon(false);
        rig.session.setInitialLibraryLoader({});
        rig.credentials.items.insert(CredentialStore::Account::Library,
                                     {QStringLiteral("client"), QStringLiteral("refresh"),
                                      OAuthFlow::kLibraryAuthorizationVersion, {}, QStringLiteral("access"),
                                      QDateTime::currentDateTimeUtc().addSecs(3600)});
        rig.session.restoreSavedSessions();
        QTRY_VERIFY(rig.session.isLibraryConnected());
        fresh(rig);

        // music files of one's own, so nothing is asked of spotify
        const QList<std::tuple<QString, QString, QString>> tracks {
            {QStringLiteral("Lighthouse"), QStringLiteral("The Two Whales"), QStringLiteral("backdrop_lighthouse.jpg")},
            {QStringLiteral("To All of You"), QStringLiteral("Syd Matters"), QStringLiteral("backdrop_oregon.jpg")},
            {QStringLiteral("Obstacles"), QStringLiteral("Syd Matters"), QStringLiteral("backdrop_doe.jpg")},
            {QStringLiteral("Spanish Sahara"), QStringLiteral("Foals"), QStringLiteral("backdrop_clouds.jpg")},
            {QStringLiteral("Santa Monica Dream"), QStringLiteral("Angus & Julia Stone"), QStringLiteral("backdrop_forest.jpg")},
            {QStringLiteral("Mt. Washington"), QStringLiteral("Local Natives"), QStringLiteral("episode1.jpg")},
            {QStringLiteral("Crosses"), QStringLiteral("José González"), QStringLiteral("episode3.jpg")},
            {QStringLiteral("Max & Chloe"), QStringLiteral("Jonathan Morali"), QStringLiteral("episode5.jpg")},
        };
        QList<Song> songs;
        for (const auto &[name, artists, cover] : tracks) {
            const QImage picture(QStringLiteral(":/qt/qml/Swiftify/resources/lis/") + cover);
            const int side = std::min(picture.width(), picture.height());
            const QString file = rig.directory.filePath(cover);
            picture.copy((picture.width() - side) / 2, (picture.height() - side) / 2, side, side)
                .scaled(640, 640, Qt::IgnoreAspectRatio, Qt::SmoothTransformation).save(file, "JPG", 92);
            Song song;
            song.name = name;
            song.artists = artists;
            song.albumName = QStringLiteral("Arcadia Bay Mixtape");
            song.artworkUrl = QUrl::fromLocalFile(file);
            song.uri = QUrl::fromLocalFile(rig.directory.filePath(name + QStringLiteral(".flac"))).toString();
            song.durationMs = 214'000;
            songs.append(song);
        }
        QFile lyrics(rig.directory.filePath(QStringLiteral("Lighthouse.lrc")));
        QVERIFY(lyrics.open(QIODevice::WriteOnly));
        const QStringList lines {QStringLiteral("The tide pulls out before the light"),
                                 QStringLiteral("Your truck is idling by the shore"),
                                 QStringLiteral("I wound the evening back tonight"),
                                 QStringLiteral("To hear you laugh an hour more"),
                                 QStringLiteral("The lighthouse turns, the lighthouse knows"),
                                 QStringLiteral("Which way the butterfly will go"),
                                 QStringLiteral("So hold the picture, let it fade"),
                                 QStringLiteral("And keep the choices that we made")};
        for (int line = 0; line < lines.size(); ++line) {
            lyrics.write(QStringLiteral("[00:%1.00]%2\n").arg(line * 6, 2, 10, QLatin1Char('0')).arg(lines[line]).toUtf8());
        }
        lyrics.close();
        rig.library.recentlyPlayed()->setSongs(songs);
        rig.player.setShowingLyrics(false);

        QQmlComponent component(&rig.engine, QUrl(QStringLiteral("qrc:/qt/qml/Swiftify/qml/Main.qml")));
        std::unique_ptr<QObject> object(component.create());
        QVERIFY2(object, qPrintable(component.errorString()));
        auto *window = qobject_cast<QQuickWindow *>(object.get());
        QVERIFY(window);
        window->resize(1280, 780);
        window->setPosition(-6000, 100);
        window->show();
        QVERIFY(QTest::qWaitForWindowExposed(window));

        rig.core.position = 25'000;
        rig.core.duration = 214'000;
        rig.player.play(songs[0], songs);
        QTRY_VERIFY(std::any_of(rig.core.pending.cbegin(), rig.core.pending.cend(),
                                [](const auto &call) { return call->name == QLatin1StringView("playFile"); }));
        rig.core.take(QStringLiteral("playFile"))->succeed();
        QTRY_VERIFY(rig.player.isPlaying());

        const auto shot = [&](const QString &name, int wait = 1500) {
            QTest::qWait(wait);
            const QImage frame = window->grabWindow();
            QVERIFY(!frame.isNull());
            keep(frame, QStringLiteral("window-") + name);
        };
        // past the episode card
        shot(QStringLiteral("home-light"), 6000);
        rig.player.setShowingLyrics(true);
        shot(QStringLiteral("lyrics-light"));
        rig.player.setShowingLyrics(false);
        rig.settings.setThemeMode(QStringLiteral("dark"));
        shot(QStringLiteral("home-dark"), 2500);
        rig.settings.setThemeMode(QStringLiteral("light"));

        eval(rig, QStringLiteral("Lis.eggs.slice(0, 11).forEach(egg => Lis.find(egg.id))"));
        eval(rig, QStringLiteral("Lis.progress(Lis.objective.on)"));
        for (const QString &tab : {QStringLiteral("photos"), QStringLiteral("objectives"), QStringLiteral("sms")}) {
            eval(rig, QStringLiteral("(Lis.journalTab = \"%1\", Lis.journalOpen = true)").arg(tab));
            shot(tab, tab == QLatin1StringView("photos") ? 7000 : 2500);
        }
        eval(rig, QStringLiteral("Lis.journalOpen = false"));

        eval(rig, QStringLiteral("(Lis.store.journalPlayer = true, UiState.immersiveOpen = true)"));
        rig.settings.setImmersivePlayerPanel(QStringLiteral("lyrics"));
        shot(QStringLiteral("journal-player"), 3500);
        // the journal takes the player's place, rather than lying over it
        const auto *behind = window->findChild<QQuickItem *>(QStringLiteral("immersiveNowPlaying"));
        QVERIFY(behind && !behind->isVisible());
        eval(rig, QStringLiteral("Lis.store.journalPlayer = false"));
        shot(QStringLiteral("immersive"), 2500);
        eval(rig, QStringLiteral("UiState.immersiveOpen = false"));
        ViewRig::settle();
    }

    void theViewsDraw_data()
    {
        QTest::addColumn<QString>("view");
        QTest::addColumn<QString>("mode");
        QTest::addColumn<QString>("before");
        for (const QString &mode : {QStringLiteral("light"), QStringLiteral("dark")}) {
            const auto row = [&](const char *name, const QString &view, const QString &before = QStringLiteral("0")) {
                QTest::newRow(qPrintable(QString::fromLatin1(name) + QLatin1Char('-') + mode)) << view << mode << before;
            };
            row("home", QStringLiteral("HomeView"));
            row("bar", QStringLiteral("PlayerBar"));
            row("immersive", QStringLiteral("ImmersivePlayer"));
            row("open-journal", QStringLiteral("ImmersivePlayer"), QStringLiteral("Lis.store.journalPlayer = true"));
            row("photos", QStringLiteral("LisJournal"), QStringLiteral("Lis.journalTab = \"photos\""));
            row("sms", QStringLiteral("LisJournal"), QStringLiteral("(Lis.text(Lis.texts[0]), Lis.journalTab = \"sms\")"));
            row("objectives", QStringLiteral("LisJournal"), QStringLiteral("Lis.journalTab = \"objectives\""));
            row("eggs", QStringLiteral("LisEasterEggs"));
        }
    }
    void theViewsDraw()
    {
        QFETCH(QString, view);
        QFETCH(QString, mode);
        QFETCH(QString, before);
        ViewRig rig;
        rig.playSomething();
        fresh(rig, mode);
        eval(rig, before);
        const auto item = rig.show(view);
        QVERIFY(item);
        QTest::qWait(400);
        rig.frame = rig.render();
        QVERIFY(!rig.frame.isNull());
        keep(rig.frame, QString::fromLatin1(QTest::currentDataTag()));
    }
};

QTEST_MAIN(LisTest)
#include "tst_lis.moc"
