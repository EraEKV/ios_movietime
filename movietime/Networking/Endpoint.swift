//
//  Endpoint.swift
//  movietime
//

import Foundation

/// Every TMDB request the app makes. Adding a request = adding a case here.
enum Endpoint {
    case popular(MediaKind, page: Int)
    case search(MediaKind, query: String, page: Int)

    private var path: String {
        switch self {
        case .popular(let kind, _):
            return "/\(kind.apiPath)/popular"
        case .search(let kind, _, _):
            return "/search/\(kind.apiPath)"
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
        }
    }

    func url(apiKey: String) -> URL? {
        var components = URLComponents(string: TMDB.apiBaseURL + path)
        components?.queryItems = queryItems + [
            URLQueryItem(name: "api_key", value: apiKey),
            URLQueryItem(name: "language", value: "en-US")
        ]
        return components?.url
    }
}
