//
//  MediaKind.swift
//  movietime
//

import Foundation

/// What the catalog shows: TMDB keeps movies and TV series in separate endpoints.
enum MediaKind: CaseIterable {
    case movie
    case series

    /// Path segment TMDB uses for this kind: /movie/popular, /tv/popular.
    var apiPath: String {
        switch self {
        case .movie: return "movie"
        case .series: return "tv"
        }
    }

    var title: String {
        switch self {
        case .movie: return "Movies"
        case .series: return "Series"
        }
    }
}
