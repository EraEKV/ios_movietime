//
//  PosterCell.swift
//  movietime
//

import Kingfisher
import UIKit

/// One poster in the catalog grid. Layout lives in Catalog.storyboard.
final class PosterCell: UICollectionViewCell {

    static let reuseIdentifier = "PosterCell"

    // MARK: - Outlets

    @IBOutlet private weak var posterImageView: UIImageView!
    @IBOutlet private weak var badgeView: UIView!
    @IBOutlet private weak var ratingLabel: UILabel!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var subtitleLabel: UILabel!

    // MARK: - Lifecycle

    override func awakeFromNib() {
        super.awakeFromNib()
        posterImageView.layer.cornerRadius = 8
        badgeView.layer.cornerRadius = 5
    }

    /// The cell is reused for another item: stop the old download,
    /// or its poster could land on the new item after scrolling.
    override func prepareForReuse() {
        super.prepareForReuse()
        posterImageView.kf.cancelDownloadTask()
        posterImageView.image = nil
    }

    // MARK: - Configuration

    func configure(with item: any MediaItem) {
        titleLabel.text = item.displayTitle
        subtitleLabel.text = [item.releaseYear, item.kind.itemTitle]
            .compactMap { $0 }
            .joined(separator: " · ")

        let tier = RatingTier(vote: item.voteAverage)
        ratingLabel.text = item.ratingText
        ratingLabel.textColor = tier.textColor
        badgeView.backgroundColor = tier.color

        posterImageView.kf.setImage(with: item.posterURL, options: [.transition(.fade(0.2))])
    }
}
