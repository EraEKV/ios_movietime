//
//  MediaDetails.swift
//  movietime
//

import Foundation

/// Full info about one movie or series, from /movie/{id} or /tv/{id}.
/// Both answers are decoded into this one struct: the fields that only one
/// kind has (title / name, runtime / number_of_seasons) are optional,
/// and the computed properties below pick whichever one came back.
struct MediaDetails: Decodable {
    let id: Int
    let title: String?
    let name: String?
    let tagline: String?
    let overview: String
    let voteAverage: Double
    let voteCount: Int
    let status: String?
    let genres: [Genre]
    /// Comes in the same answer thanks to `append_to_response=videos`.
    let videos: VideoList?
    /// Comes in the same answer thanks to `append_to_response=external_ids`.
    /// Holds the IMDb id, which the Kinopoisk lookup needs. For movies TMDB also
    /// puts `imdb_id` at the top level; `external_ids` is the one key that works for
    /// both movies and series.
    let externalIDs: ExternalIDs?
    /// ISO 639-1 code of the original language: "en", "ko".
    let originalLanguage: String?

    // Movies only
    let runtime: Int?
    /// "2024-09-12", or "" when unknown.
    let releaseDate: String?

    // Series only
    let numberOfSeasons: Int?
    let numberOfEpisodes: Int?
    /// "2008-01-20", or "" when unknown.
    let firstAirDate: String?

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case name
        case tagline
        case overview
        case voteAverage = "vote_average"
        case voteCount = "vote_count"
        case status
        case genres
        case videos
        case externalIDs = "external_ids"
        case originalLanguage = "original_language"
        case runtime
        case releaseDate = "release_date"
        case numberOfSeasons = "number_of_seasons"
        case numberOfEpisodes = "number_of_episodes"
        case firstAirDate = "first_air_date"
    }
}

struct Genre: Decodable {
    let id: Int
    let name: String
}

/// The `external_ids` block: ids for this title on other databases. Only IMDb is used.
struct ExternalIDs: Decodable {
    let imdbID: String?

    private enum CodingKeys: String, CodingKey {
        case imdbID = "imdb_id"
    }
}

extension MediaDetails {
    /// The IMDb id ("tt0133093"), or nil when TMDB has none. Used to find the title
    /// on Kinopoisk. TMDB sends an empty string when it is unknown.
    var imdbID: String? {
        guard let id = externalIDs?.imdbID, !id.isEmpty else { return nil }
        return id
    }
}

// MARK: - Text for the detail screen

extension MediaDetails {

    /// "Drama, Crime", or nil when TMDB has no genres for the item.
    var genresText: String? {
        genres.isEmpty ? nil : genres.map(\.name).joined(separator: ", ")
    }

    /// TMDB sends an empty string when there is no tagline.
    var taglineText: String? {
        guard let tagline, !tagline.isEmpty else { return nil }
        return tagline
    }

    /// "2h 22m" for a movie, "3 seasons" for a series.
    var lengthText: String? {
        if let runtime, runtime > 0 {
            let hours = runtime / 60
            let minutes = runtime % 60
            return hours > 0 ? "\(hours)h \(minutes)m" : "\(minutes)m"
        }
        if let numberOfSeasons, numberOfSeasons > 0 {
            return numberOfSeasons == 1 ? "1 season" : "\(numberOfSeasons) seasons"
        }
        return nil
    }

    /// "12,345 votes on TMDB".
    var votesText: String {
        let number = NumberFormatter.localizedString(from: NSNumber(value: voteCount), number: .decimal)
        return "\(number) votes on TMDB"
    }

    /// The video to show in the "Trailer" section: an official YouTube trailer if there is one,
    /// otherwise any YouTube trailer, otherwise a teaser. nil hides the section.
    var trailer: Video? {
        let youTube = (videos?.results ?? []).filter { $0.site == "YouTube" }
        return youTube.first { $0.type == "Trailer" && $0.official == true }
            ?? youTube.first { $0.type == "Trailer" }
            ?? youTube.first { $0.type == "Teaser" }
    }

    /// Rows of the "Details" card, only for the facts TMDB actually sent.
    /// The length is not repeated here: it is already in the subtitle under the title.
    var facts: [Fact] {
        var facts: [Fact] = []
        if let date = Self.displayDate(releaseDate) {
            facts.append(Fact(title: "Release date", value: date))
        }
        if let date = Self.displayDate(firstAirDate) {
            facts.append(Fact(title: "First aired", value: date))
        }
        if let status, !status.isEmpty {
            facts.append(Fact(title: "Status", value: status))
        }
        if let numberOfEpisodes, numberOfEpisodes > 0 {
            facts.append(Fact(title: "Episodes", value: String(numberOfEpisodes)))
        }
        if let language = Self.languageName(originalLanguage) {
            facts.append(Fact(title: "Language", value: language))
        }
        return facts
    }

    // MARK: - Formatting

    /// TMDB dates come as "2024-09-12".
    private static let apiDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    /// "Sep 12, 2024", in English like the rest of the app.
    private static let displayDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateStyle = .medium
        return formatter
    }()

    private static func displayDate(_ apiDate: String?) -> String? {
        guard let apiDate, let date = apiDateFormatter.date(from: apiDate) else { return nil }
        return displayDateFormatter.string(from: date)
    }

    /// "en" → "English", "ko" → "Korean".
    private static func languageName(_ code: String?) -> String? {
        guard let code, !code.isEmpty else { return nil }
        return Locale(identifier: "en_US").localizedString(forLanguageCode: code)
    }
}

/// One row of the "Details" card: "Status" – "Released".
struct Fact {
    let title: String
    let value: String
}
