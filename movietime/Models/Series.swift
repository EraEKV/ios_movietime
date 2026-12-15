//
//  Series.swift
//  movietime
//

import Foundation

struct Series: Decodable {
    let id: Int
    let name: String
    let overview: String
    let posterPath: String?
    let firstAirDate: String?
    let voteAverage: Double

    private enum CodingKeys: String, CodingKey {
        case id
        case name
        case overview
        case posterPath = "poster_path"
        case firstAirDate = "first_air_date"
        case voteAverage = "vote_average"
    }
}

// MARK: - MediaItem

extension Series: MediaItem {
    var displayTitle: String { name }
    var releaseYear: String? { year(from: firstAirDate) }
    var kind: MediaKind { .series }
}
