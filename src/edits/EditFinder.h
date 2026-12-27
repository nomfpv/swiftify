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

#pragma once

#include "spotify/SpotifyTypes.h"

#include <QHash>
#include <QJsonArray>
#include <QJsonObject>
#include <QObject>
#include <QPointer>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

#include <functional>
#include <optional>

class QQmlEngine;
class QJSEngine;

namespace swiftify {

class PlaybackController;
class Settings;
class EditJob;

/// fan edits of what is playing, found on youtube as it starts: searched,
/// the likeliest few downloaded at once, and each matched against the song
/// so the lyrics run in time over it, sped up, slowed or cut. the next song
/// in the queue is fetched while this one plays. the videos live in one
/// folder (edits/videos in the app's cache by default) that holds only the songs playing
/// and next, and is emptied when edits start; all else (cookies, what was
/// found, the sound matched by) stays in the app's cache. switched off, it does
/// nothing at all: no process, no file, not even a look at the disk.
class EditFinder : public QObject {
    Q_OBJECT
    QML_NAMED_ELEMENT(Edits)
    QML_SINGLETON

    /// the playing song's edits, best first: {url, title, channel, views,
    /// speed, offsetMs, correlation, durationMs, webUrl}
    Q_PROPERTY(QVariantList edits READ edits NOTIFY editsChanged FINAL)
    Q_PROPERTY(int count READ count NOTIFY editsChanged FINAL)
    Q_PROPERTY(bool searching READ isSearching NOTIFY editsChanged FINAL)
    Q_PROPERTY(QString status READ status NOTIFY editsChanged FINAL)
    /// yt-dlp and ffmpeg were found, and edits are switched on
    Q_PROPERTY(bool available READ isAvailable NOTIFY availableChanged FINAL)

public:
    EditFinder(PlaybackController *player, Settings *settings, QObject *parent = nullptr);
    ~EditFinder() override;

    static EditFinder *create(QQmlEngine *, QJSEngine *);

    QVariantList edits() const;
    int count() const { return int(edits().size()); }
    bool isSearching() const;
    QString status() const;
    bool isAvailable() const;

    QString ytDlp() const { return m_ytDlp; }
    QString ffmpeg() const { return m_ffmpeg; }
    QString curl() const { return m_curl; }
    /// runs `ready` with the exported cookies (empty without any) once they
    /// have been read from the browser
    void withCookies(QObject *context, const std::function<void(const QString &)> &ready);
    /// youtube asked a download to sign in: the cookies are read again
    void cookiesRejected();
    /// what was found for a song lately, matched already; an empty list
    /// is a song with none
    std::optional<QJsonArray> remembered(const QString &key) const;
    void remember(const QString &key, const QJsonArray &edits);

    /// searches the playing song again, from scratch
    Q_INVOKABLE void refresh();

signals:
    void editsChanged();
    void availableChanged();

private:
    void followPlayer();
    void prepare();
    void discard(const QString &folder);
    EditJob *jobFor(const Song &song, bool start);
    void startNextWhenIdle();
    void sweep();
    void exportCookies();
    QString cookieSource() const;
    static QString keyOf(const Song &song);

    PlaybackController *m_player;
    Settings *m_settings;
    QString m_root;
    QString m_home;
    QString m_ytDlp;
    QString m_ffmpeg;
    QString m_cookies;
    QString m_curl;
    bool m_cookiesReady = false;
    bool m_prepared = false;
    bool m_preparing = false;
    int m_folders = 0;
    bool m_exportingCookies = false;
    qint64 m_cookiesExportedAt = 0;
    QList<std::pair<QPointer<QObject>, std::function<void(const QString &)>>> m_waitingForCookies;
    QHash<QString, EditJob *> m_jobs;
    QString m_currentKey;
    QString m_nextKey;
    // index.json in the cache: no videos, only which fit which song
    QJsonObject m_memory;
    Song m_next;
};

} // namespace swiftify
