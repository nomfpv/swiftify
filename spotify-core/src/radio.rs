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

//! songs to go on with once the queue runs out, the way spotify's own app
//! keeps playing after the last song: its autoplay context for what played,
//! else the radio station of the last song.
//!
//! the result is json shaped like the web api's `/artists/{id}/top-tracks`
//! response, as the top songs are, so the front end reads it the same way.

use std::collections::HashSet;

use librespot::{
    core::{Session, SpotifyId, SpotifyUri},
    protocol::autoplay_context_request::AutoplayContextRequest,
};
use serde::Serialize;
use serde_json::Value;

use crate::playlist::{TrackPayload, track_metadata};

/// enough for a while, few enough to read quickly
const RADIO_TRACK_COUNT: usize = 25;
/// how many follow-up pages are fetched when the first has too few songs
const MAX_EXTRA_PAGES: usize = 3;

/// `seed_uri` is what played (a song, an album, a playlist), `recent_uris`
/// the songs that played last, oldest first; those are left out
pub async fn radio_tracks_json(
    session: &Session,
    seed_uri: &str,
    recent_uris: &[String],
) -> Result<String, String> {
    let recent: HashSet<&str> = recent_uris.iter().map(String::as_str).collect();
    // when autoplay has nothing, the radio is asked instead
    let mut uris = autoplay_uris(session, seed_uri, recent_uris)
        .await
        .unwrap_or_default();
    uris.retain(|uri| !recent.contains(uri.as_str()));
    if uris.is_empty() {
        let station_seed = recent_uris
            .last()
            .map(String::as_str)
            .filter(|uri| uri.starts_with("spotify:track:"))
            .unwrap_or(seed_uri);
        uris = station_uris(session, station_seed, recent_uris).await?;
        uris.retain(|uri| !recent.contains(uri.as_str()));
    }
    dedupe(&mut uris);
    uris.truncate(RADIO_TRACK_COUNT);
    if uris.is_empty() {
        return Err(format!("Spotify had nothing to play after {seed_uri}"));
    }

    let found = track_metadata(session, &uris).await?;
    let tracks = uris
        .iter()
        .filter_map(|uri| found.get(uri).cloned())
        .collect();
    serde_json::to_string(&RadioPayload { tracks })
        .map_err(|error| format!("failed to encode the songs to go on with: {error}"))
}

async fn autoplay_uris(
    session: &Session,
    seed_uri: &str,
    recent_uris: &[String],
) -> Result<Vec<String>, String> {
    let request = AutoplayContextRequest {
        context_uri: Some(seed_uri.to_owned()),
        recent_track_uri: recent_uris.to_vec(),
        ..Default::default()
    };
    let context = session
        .spclient()
        .get_autoplay_context(&request)
        .await
        .map_err(|error| format!("Spotify would not send what plays next: {error}"))?;

    let mut uris = Vec::new();
    let mut more_pages = Vec::new();
    for page in &context.pages {
        uris.extend(
            page.tracks
                .iter()
                .map(|track| track.uri().to_owned())
                .filter(|uri| uri.starts_with("spotify:track:")),
        );
        for url in [page.page_url(), page.next_page_url()] {
            if !url.is_empty() {
                more_pages.push(url.to_owned());
            }
        }
    }
    for url in more_pages.into_iter().take(MAX_EXTRA_PAGES) {
        if uris.len() >= RADIO_TRACK_COUNT {
            break;
        }
        // a page that will not load is gone without; the others still count
        if let Ok(bytes) = session.spclient().get_next_page(&url).await {
            uris.extend(track_uris_in_json(&bytes));
        }
    }
    Ok(uris)
}

/// the songs of a song's radio station
async fn station_uris(
    session: &Session,
    seed_uri: &str,
    recent_uris: &[String],
) -> Result<Vec<String>, String> {
    let previous: Vec<SpotifyId> = recent_uris
        .iter()
        .filter_map(|uri| match SpotifyUri::from_uri(uri) {
            Ok(SpotifyUri::Track { id }) => Some(id),
            _ => None,
        })
        .collect();
    let station = format!("spotify:station:{}", seed_uri.trim_start_matches("spotify:"));
    let bytes = session
        .spclient()
        .get_apollo_station("stations", &station, Some(RADIO_TRACK_COUNT * 2), previous, true)
        .await
        .map_err(|error| format!("Spotify would not send a radio for {seed_uri}: {error}"))?;
    Ok(track_uris_in_json(&bytes))
}

/// every song uri anywhere in a json response, in order
fn track_uris_in_json(bytes: &[u8]) -> Vec<String> {
    fn walk(value: &Value, out: &mut Vec<String>) {
        match value {
            Value::String(text) if text.starts_with("spotify:track:") => out.push(text.clone()),
            Value::Array(items) => items.iter().for_each(|item| walk(item, out)),
            Value::Object(fields) => fields.values().for_each(|field| walk(field, out)),
            _ => {}
        }
    }
    let mut uris = Vec::new();
    if let Ok(value) = serde_json::from_slice::<Value>(bytes) {
        walk(&value, &mut uris);
    }
    dedupe(&mut uris);
    uris
}

fn dedupe(uris: &mut Vec<String>) {
    let mut seen = HashSet::new();
    uris.retain(|uri| seen.insert(uri.clone()));
}

#[derive(Serialize)]
struct RadioPayload {
    tracks: Vec<TrackPayload>,
}

#[cfg(test)]
mod tests {
    use super::track_uris_in_json;

    #[test]
    fn song_uris_are_found_anywhere_once() {
        let json = br#"{"tracks":[{"uri":"spotify:track:a","metadata":{"x":"spotify:album:b"}},
            {"uri":"spotify:track:c"}],"next":{"uri":"spotify:track:a"}}"#;
        assert_eq!(track_uris_in_json(json), ["spotify:track:a", "spotify:track:c"]);
        assert!(track_uris_in_json(b"not json").is_empty());
    }
}
