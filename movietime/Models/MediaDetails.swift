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

    // Movies only
    let runtime: Int?

    // Series only
    let numberOfSeasons: Int?
    let numberOfEpisodes: Int?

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
        case runtime
        case numberOfSeasons = "number_of_seasons"
        case numberOfEpisodes = "number_of_episodes"
    }
}

struct Genre: Decodable {
    let id: Int
    let name: String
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

    /// Lines for the "Details" section, only for the facts TMDB actually sent.
    var factsText: String? {
        var lines: [String] = []
        if let status, !status.isEmpty {
            lines.append("Status: \(status)")
        }
        if let lengthText {
            lines.append("Length: \(lengthText)")
        }
        if let numberOfEpisodes, numberOfEpisodes > 0 {
            lines.append("Episodes: \(numberOfEpisodes)")
        }
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }
}
