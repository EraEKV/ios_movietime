//
//  RatingTier.swift
//  movietime
//

import UIKit

/// Colour band of a TMDB score, as in the design's rating badges.
/// Used by the catalog cell and the detail screen.
enum RatingTier {
    case great
    case good
    case fine
    case weak
    case skip

    init(vote: Double) {
        switch vote {
        case 8.5...:
            self = .great
        case 7.5..<8.5:
            self = .good
        case 6.5..<7.5:
            self = .fine
        case 5..<6.5:
            self = .weak
        default:
            self = .skip
        }
    }

    var color: UIColor {
        UIColor(named: colorName) ?? .systemGray
    }

    /// Dark text on every badge except the red one, where white reads better.
    var textColor: UIColor {
        switch self {
        case .skip:
            return .white
        case .great, .good, .fine, .weak:
            return UIColor(red: 0x12 / 255, green: 0x14 / 255, blue: 0x17 / 255, alpha: 1)
        }
    }

    private var colorName: String {
        switch self {
        case .great: return "RatingGreat"
        case .good: return "RatingGood"
        case .fine: return "RatingFine"
        case .weak: return "RatingWeak"
        case .skip: return "RatingSkip"
        }
    }
}
