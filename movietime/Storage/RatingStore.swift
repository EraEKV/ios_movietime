//
//  RatingStore.swift
//  movietime
//

import Foundation

/// Keeps the user's ratings between app launches, in UserDefaults.
///
/// All ratings are one dictionary [key: UserRating], saved as JSON with Codable.
/// A struct, not a class: it keeps no state of its own. Everything lives in
/// UserDefaults, so every copy of the store reads and writes the same data.
struct RatingStore {

    private let defaults: UserDefaults
    private let storageKey = "userRatings"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    // MARK: - Public API

    /// nil when the user has never rated this item.
    func rating(for item: any MediaItem) -> UserRating? {
        loadAll()[key(for: item)]
    }

    func save(_ rating: UserRating, for item: any MediaItem) {
        var ratings = loadAll()
        ratings[key(for: item)] = rating
        saveAll(ratings)
    }

    func removeRating(for item: any MediaItem) {
        var ratings = loadAll()
        ratings[key(for: item)] = nil
        saveAll(ratings)
    }

    // MARK: - Private

    /// Movie 1399 and series 1399 are different items in TMDB,
    /// so the kind is part of the key: "movie-1399", "tv-1399".
    private func key(for item: any MediaItem) -> String {
        "\(item.kind.apiPath)-\(item.id)"
    }

    private func loadAll() -> [String: UserRating] {
        guard let data = defaults.data(forKey: storageKey),
              let ratings = try? JSONDecoder().decode([String: UserRating].self, from: data) else {
            return [:]
        }
        return ratings
    }

    private func saveAll(_ ratings: [String: UserRating]) {
        guard let data = try? JSONEncoder().encode(ratings) else { return }
        defaults.set(data, forKey: storageKey)
    }
}
