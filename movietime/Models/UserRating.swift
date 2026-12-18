//
//  UserRating.swift
//  movietime
//

import Foundation

/// Where the user is with an item. The raw value is the segment index
/// in the Rate screen's segmented control, and the value saved on disk.
enum WatchStatus: Int, Codable, CaseIterable {
    case wantToWatch
    case watching
    case watched

    var title: String {
        switch self {
        case .wantToWatch: return "Want to watch"
        case .watching: return "Watching"
        case .watched: return "Watched"
        }
    }
}

/// The user's own rating of one movie or series, made on the Rate screen.
/// A struct: it is plain data that is copied around, it has no identity.
struct UserRating: Codable, Equatable {
    var status: WatchStatus
    /// 1...10, the stars on the Rate screen.
    var score: Int
    var recommends: Bool
    var note: String

    /// What the Rate form shows for an item that was never rated.
    static let initial = UserRating(status: .watched, score: 7, recommends: false, note: "")

    /// Nothing to score yet if the user hasn't started watching.
    var hasScore: Bool {
        status != .wantToWatch
    }

    var scoreText: String {
        "\(score)/10"
    }

    /// "Watched · 8/10 · Recommended", for the detail screen.
    var summary: String {
        var parts = [status.title]
        if hasScore {
            parts.append(scoreText)
        }
        if recommends {
            parts.append("Recommended")
        }
        return parts.joined(separator: " · ")
    }
}
