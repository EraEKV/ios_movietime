//
//  MediaItem.swift
//  movietime
//

import Foundation

/// Common shape of a catalog item. `Movie` and `Series` decode different
/// JSON keys (title / name, release_date / first_air_date), but the screens
/// only need what is listed here.
protocol MediaItem {
    var id: Int { get }
    var displayTitle: String { get }
    var overview: String { get }
    var posterPath: String? { get }
    var voteAverage: Double { get }
    var releaseYear: String? { get }
    var kind: MediaKind { get }
}

// MARK: - Shared helpers

extension MediaItem {
    var posterURL: URL? {
        TMDB.imageURL(path: posterPath, size: .w342)
    }

    /// "8.4" — one decimal, as on the design's rating badges.
    var ratingText: String {
        String(format: "%.1f", voteAverage)
    }

    /// TMDB dates look like "2023-04-12" and can be empty, so the year is optional.
    func year(from date: String?) -> String? {
        guard let date, date.count >= 4 else { return nil }
        return String(date.prefix(4))
    }
}
