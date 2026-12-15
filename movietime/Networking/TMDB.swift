//
//  TMDB.swift
//  movietime
//

import Foundation

/// TMDB addresses and the access token. A case-less enum is used as a namespace:
/// it can't be instantiated by mistake.
enum TMDB {
    static let apiBaseURL = "https://api.themoviedb.org/3"
    static let imageBaseURL = "https://image.tmdb.org/t/p"

    enum ImageSize: String {
        case w185
        case w342
        case w500
    }

    /// "API Read Access Token", sent as `Authorization: Bearer <token>`.
    /// Read from Info.plist, which gets it from Config/Secrets.xcconfig at build time.
    /// nil when the token was not set, so the app can show an error instead of crashing.
    static var accessToken: String? {
        guard let token = Bundle.main.object(forInfoDictionaryKey: "TMDBAccessToken") as? String else {
            return nil
        }
        let trimmed = token.trimmingCharacters(in: .whitespaces)
        let isPlaceholder = trimmed.isEmpty || trimmed == "paste_your_token_here"
        return isPlaceholder ? nil : trimmed
    }

    static func imageURL(path: String?, size: ImageSize) -> URL? {
        guard let path else { return nil }
        return URL(string: imageBaseURL + "/" + size.rawValue + path)
    }
}
