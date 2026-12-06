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

#include <QByteArray>
#include <QList>

namespace swiftify::edits {

/// what the decoder is asked for: mono, 16 bit, at this rate
inline constexpr int kSampleRate = 11025;

/// where an edit sits in the song: song time = offset + edit time × speed.
/// a sped up edit has a speed above 1, a slowed one below.
struct Alignment {
    double correlation = 0;
    double speed = 1;
    double offsetSeconds = 0;
    /// its halves sit where one speed and one start put them: it plays the
    /// song through, rather than looping or cutting it about, so it can be
    /// held to the song
    bool linear = false;
};

/// how strongly something is struck, frame by frame: the rise of the log
/// spectrum summed over every band, which a change of speed or pitch moves
/// but does not remove
QList<float> onsetCurve(const QByteArray &pcm16);

/// tries every speed from 0.70× to 1.45× and every place in the song, and
/// returns the best match. a correlation under ~0.45 means it is not this
/// song, or cut about too much to follow.
Alignment align(const QList<float> &song, const QList<float> &edit);

} // namespace swiftify::edits
