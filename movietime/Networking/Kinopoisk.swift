//
//  Kinopoisk.swift
//  movietime
//

import Foundation

/// The full-movie player, and how its id is found.
///
/// TMDB has no video files of its own, so to actually play a title the app uses the
/// iframe.cloud player, which is addressed by a Kinopoisk film id, not a TMDB id.
/// That id is looked up in two ways, most accurate first:
///   1. the Kinopoisk API (api.poiskkino.dev, a kinopoisk.dev mirror), by IMDb id — needs a key;
///   2. Wikidata, by TMDB id — public, no key, but its data is not always right.
///
/// Ported from the React Movietime project (api/_lib/kinopoisk.ts + src/utils/kinopoisk.ts).
enum Kinopoisk {

    /// Wikidata property ids. The TMDB id lives under a different property for
    /// movies and series; the Kinopoisk film id is always P2603.
    private enum Property {
        static let tmdbMovie = "P4947"
        static let tmdbSeries = "P4983"
        static let kinopoiskFilm = "P2603"
    }

    /// Gives up a little faster than the whole app default: the player section is
    /// extra, so a slow lookup should fall back to "no player" rather than hang.
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 12
        return URLSession(configuration: configuration)
    }()

    /// The Kinopoisk API key (header X-API-KEY), read from Info.plist, which gets it from
    /// Config/Secrets.xcconfig at build time. nil when it was not set, so the app skips the
    /// API and uses only the Wikidata fallback.
    private static var apiKey: String? {
        guard let key = Bundle.main.object(forInfoDictionaryKey: "KinopoiskAPIKey") as? String else {
            return nil
        }
        let trimmed = key.trimmingCharacters(in: .whitespaces)
        let isPlaceholder = trimmed.isEmpty || trimmed == "paste_your_kinopoisk_key_here"
        return isPlaceholder ? nil : trimmed
    }

    /// The iframe.cloud player page for a Kinopoisk film id. `/iframe` plays the
    /// video itself (the same path the React app embeds).
    static func playerURL(kpId: Int) -> URL? {
        URL(string: "https://iframe.cloud/iframe/\(kpId)")
    }

    /// The Kinopoisk film id of a title: the API by IMDb id first, then Wikidata by TMDB id.
    /// `nil` from both means no match (so the player section stays hidden). The completion is
    /// always called on the main thread.
    static func findID(
        kind: MediaKind,
        tmdbID: Int,
        imdbID: String?,
        completion: @escaping (Int?) -> Void
    ) {
        // 1. The Kinopoisk API, if there is a key and TMDB gave us an IMDb id.
        if let apiKey, let imdbID {
            findByAPI(imdbID: imdbID, key: apiKey) { kpId in
                if let kpId {
                    completion(kpId)
                } else {
                    // The API knows nothing: fall back to Wikidata.
                    findByWikidata(kind: kind, tmdbID: tmdbID, completion: completion)
                }
            }
            return
        }

        // 2. No key (or no IMDb id): Wikidata only.
        findByWikidata(kind: kind, tmdbID: tmdbID, completion: completion)
    }

    // MARK: - Kinopoisk API (by IMDb id)

    private static func findByAPI(
        imdbID: String,
        key: String,
        completion: @escaping (Int?) -> Void
    ) {
        var components = URLComponents(string: "https://api.poiskkino.dev/v1.5/movie")
        components?.queryItems = [
            URLQueryItem(name: "limit", value: "1"),
            URLQueryItem(name: "externalId.imdb", value: imdbID),
            URLQueryItem(name: "selectFields", value: "id")
        ]
        guard let url = components?.url else {
            DispatchQueue.main.async { completion(nil) }
            return
        }

        var request = URLRequest(url: url)
        request.setValue(key, forHTTPHeaderField: "X-API-KEY")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let task = session.dataTask(with: request) { data, response, _ in
            let kpId = Self.parseAPI(data: data, response: response)
            DispatchQueue.main.async { completion(kpId) }
        }
        task.resume()
    }

    /// Pulls `docs[0].id` out of the kinopoisk.dev answer:
    /// `{ "docs": [ { "id": 301 } ] }`.
    private static func parseAPI(data: Data?, response: URLResponse?) -> Int? {
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            return nil
        }
        guard
            let data,
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let docs = json["docs"] as? [[String: Any]],
            let first = docs.first,
            let kpId = first["id"] as? Int
        else {
            return nil
        }
        return kpId
    }

    // MARK: - Wikidata (by TMDB id)

    /// The Kinopoisk film id of the title with this TMDB id, via the Wikidata SPARQL
    /// endpoint. Completes on the main thread; `nil` means Wikidata has no match.
    private static func findByWikidata(
        kind: MediaKind,
        tmdbID: Int,
        completion: @escaping (Int?) -> Void
    ) {
        guard let url = sparqlURL(kind: kind, tmdbID: tmdbID) else {
            DispatchQueue.main.async { completion(nil) }
            return
        }

        var request = URLRequest(url: url)
        request.setValue("application/sparql-results+json", forHTTPHeaderField: "Accept")
        // Wikidata asks every client to name itself; no personal data goes here.
        request.setValue("Movietime/1.0", forHTTPHeaderField: "User-Agent")

        let task = session.dataTask(with: request) { data, response, _ in
            let kpId = Self.parseWikidata(data: data, response: response)
            DispatchQueue.main.async { completion(kpId) }
        }
        task.resume()
    }

    private static func sparqlURL(kind: MediaKind, tmdbID: Int) -> URL? {
        let tmdbProperty = kind == .movie ? Property.tmdbMovie : Property.tmdbSeries
        let query = """
        SELECT ?kpId WHERE {
          ?item wdt:\(tmdbProperty) "\(tmdbID)" .
          ?item wdt:\(Property.kinopoiskFilm) ?kpId .
        }
        LIMIT 1
        """

        var components = URLComponents(string: "https://query.wikidata.org/sparql")
        components?.queryItems = [
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "format", value: "json")
        ]
        return components?.url
    }

    /// Pulls the first `kpId` binding out of a SPARQL JSON answer.
    /// The shape is `{ "results": { "bindings": [ { "kpId": { "value": "301" } } ] } }`.
    private static func parseWikidata(data: Data?, response: URLResponse?) -> Int? {
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            return nil
        }
        guard
            let data,
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let results = json["results"] as? [String: Any],
            let bindings = results["bindings"] as? [[String: Any]],
            let first = bindings.first,
            let kpId = first["kpId"] as? [String: Any],
            let value = kpId["value"] as? String
        else {
            return nil
        }
        return Int(value)
    }
}
