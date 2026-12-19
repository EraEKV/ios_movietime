//
//  Endpoint.swift
//  movietime
//

import Foundation

/// Every TMDB request the app makes. Adding a request = adding a case here.
enum Endpoint {
    case popular(MediaKind, page: Int)
    case search(MediaKind, query: String, page: Int)
    case details(MediaKind, id: Int)

    private var path: String {
        switch self {
        case .popular(let kind, _):
            return "/\(kind.apiPath)/popular"
        case .search(let kind, _, _):
            return "/search/\(kind.apiPath)"
        case .details(let kind, let id):
            return "/\(kind.apiPath)/\(id)"
        }
    }

    private var queryItems: [URLQueryItem] {
        switch self {
        case .popular(_, let page):
            return [URLQueryItem(name: "page", value: String(page))]
        case .search(_, let query, let page):
            return [
                URLQueryItem(name: "query", value: query),
                URLQueryItem(name: "page", value: String(page))
            ]
        case .details:
            // Trailers and the IMDb id come in the same request instead of extra calls
            // to /videos and /external_ids. The IMDb id is what the Kinopoisk lookup needs.
            return [URLQueryItem(name: "append_to_response", value: "videos,external_ids")]
        }
    }

    var url: URL? {
        var components = URLComponents(string: TMDB.apiBaseURL + path)
        components?.queryItems = queryItems + [URLQueryItem(name: "language", value: "en-US")]
        return components?.url
    }
}
