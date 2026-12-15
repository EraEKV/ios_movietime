//
//  Movie.swift
//  movietime
//

import Foundation

struct Movie: Decodable {
    let id: Int
    let title: String
    let overview: String
    let posterPath: String?
    let releaseDate: String?
    let voteAverage: Double

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case overview
        case posterPath = "poster_path"
        case releaseDate = "release_date"
        case voteAverage = "vote_average"
    }
}

// MARK: - MediaItem

extension Movie: MediaItem {
    var displayTitle: String { title }
    var releaseYear: String? { year(from: releaseDate) }
    var kind: MediaKind { .movie }
}
