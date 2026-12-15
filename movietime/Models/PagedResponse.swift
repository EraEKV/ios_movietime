//
//  PagedResponse.swift
//  movietime
//

import Foundation

/// TMDB wraps every list in the same envelope: { page, results, total_pages }.
struct PagedResponse<Item: Decodable>: Decodable {
    let page: Int
    let results: [Item]
    let totalPages: Int

    private enum CodingKeys: String, CodingKey {
        case page
        case results
        case totalPages = "total_pages"
    }
}
