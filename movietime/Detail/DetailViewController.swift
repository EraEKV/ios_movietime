//
//  DetailViewController.swift
//  movietime
//

import Kingfisher
import UIKit

/// Screen 2: full info about one movie or series, and the user's own rating.
///
/// What the catalog already knows (title, poster, score, overview) is shown at once;
/// the rest (genres, length, tagline, status) is loaded from TMDB.
/// The movie and its trailer open in a separate full-screen player (PlayerViewController).
final class DetailViewController: UIViewController {

    /// State of the details request. Every change goes through `render(_:)`.
    private enum State {
        case loading
        case loaded(MediaDetails)
        case failed(APIError)
    }

    // MARK: - Outlets

    @IBOutlet private weak var posterImageView: UIImageView!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var subtitleLabel: UILabel!
    @IBOutlet private weak var badgeView: UIView!
    @IBOutlet private weak var scoreLabel: UILabel!
    @IBOutlet private weak var votesLabel: UILabel!
    @IBOutlet private weak var genresLabel: UILabel!
    @IBOutlet private weak var taglineLabel: UILabel!
    @IBOutlet private weak var overviewLabel: UILabel!

    /// The "Rate this movie" card: tapping anywhere on it opens the Rate form.
    @IBOutlet private weak var ratingCardView: UIView!
    @IBOutlet private weak var rateIconView: UIImageView!
    @IBOutlet private weak var rateTitleLabel: UILabel!
    @IBOutlet private weak var rateSubtitleLabel: UILabel!
    @IBOutlet private weak var rateChevronView: UIImageView!

    /// "Watch movie" and "Trailer", side by side. Hidden until the details are in.
    @IBOutlet private weak var buttonRow: UIStackView!
    @IBOutlet private weak var watchButton: UIButton!
    @IBOutlet private weak var trailerButton: UIButton!

    @IBOutlet private weak var loadingView: UIStackView!
    @IBOutlet private weak var activityIndicator: UIActivityIndicatorView!
    @IBOutlet private weak var errorView: UIStackView!
    @IBOutlet private weak var errorLabel: UILabel!
    /// The "Details" card. Its rows are added in code: how many depends on the item.
    @IBOutlet private weak var factsCardView: UIView!
    @IBOutlet private weak var factsStack: UIStackView!

    // MARK: - Properties

    /// Set by CatalogViewController in prepare(for:sender:) before the push.
    var item: (any MediaItem)?

    /// Segue to the Rate form, set in Detail.storyboard. Triggered from code
    /// when the rating card is tapped.
    private let showRateSegue = "showRate"

    private let client = TMDBClient()
    private let ratingStore = RatingStore()

    /// Kept from the loaded details: the IMDb id for the Kinopoisk lookup,
    /// and the trailer for the "Trailer" button.
    private var imdbID: String?
    private var trailer: Video?

    /// True while the Kinopoisk id is being looked up, so a second tap does nothing.
    private var isSearching = false

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        posterImageView.layer.cornerRadius = 10
        badgeView.layer.cornerRadius = 6
        ratingCardView.layer.cornerRadius = 12
        factsCardView.layer.cornerRadius = 12
        setUpRatingCard()
        setUpButtons()

        guard let item else { return }
        showBasicInfo(of: item)
        showUserRating(ratingStore.rating(for: item))
        loadDetails()
    }

    // MARK: - Navigation

    /// Passes the item's title and current rating forward to the Rate form,
    /// and sets this screen as the form's delegate to get the answer back.
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard segue.identifier == showRateSegue,
              let navigation = segue.destination as? UINavigationController,
              let rate = navigation.topViewController as? RateViewController,
              let item else {
            return
        }
        rate.delegate = self
        rate.itemTitle = item.displayTitle
        rate.existingRating = ratingStore.rating(for: item)
    }

    // MARK: - Actions

    @IBAction private func retryTapped(_ sender: UIButton) {
        loadDetails()
    }

    @objc private func ratingCardTapped() {
        performSegue(withIdentifier: showRateSegue, sender: self)
    }

    /// "Watch movie": finds the Kinopoisk id (API by IMDb id, then Wikidata) and opens
    /// the full movie in the player. The button says "Searching…" meanwhile.
    @IBAction private func watchTapped(_ sender: UIButton) {
        guard let item, !isSearching else { return }
        isSearching = true
        watchButton.isEnabled = false
        watchButton.configuration?.title = "Searching…"

        Kinopoisk.findID(kind: item.kind, tmdbID: item.id, imdbID: imdbID) { [weak self] kpId in
            guard let self else { return }
            self.isSearching = false
            self.watchButton.isEnabled = true
            self.watchButton.configuration?.title = "Watch movie"

            guard let kpId, let url = Kinopoisk.playerURL(kpId: kpId) else {
                self.showMovieNotFound()
                return
            }
            self.openPlayer(URLRequest(url: url), subtitle: "Full movie")
        }
    }

    @IBAction private func trailerTapped(_ sender: UIButton) {
        guard let trailer, let request = YouTube.playerRequest(for: trailer) else { return }
        openPlayer(request, subtitle: "Trailer")
    }

    // MARK: - Data

    private func loadDetails() {
        guard let item else { return }
        render(.loading)
        client.fetchDetails(kind: item.kind, id: item.id) { [weak self] result in
            switch result {
            case .success(let details):
                self?.render(.loaded(details))
            case .failure(let error):
                self?.render(.failed(error))
            }
        }
    }

    // MARK: - Player

    private func openPlayer(_ request: URLRequest, subtitle: String) {
        guard let item else { return }
        let player = PlayerViewController(request: request, title: item.displayTitle, subtitle: subtitle)
        present(player, animated: true)
    }

    private func showMovieNotFound() {
        let alert = UIAlertController(
            title: "Movie not found",
            message: "Couldn't find this title on Kinopoisk. The trailer is still available.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    // MARK: - Setup

    /// The card is a plain view in the storyboard; a tap gesture makes the whole card
    /// a button. Its labels and icons don't take touches, so the tap reaches the card.
    private func setUpRatingCard() {
        rateChevronView.image = UIImage(systemName: "chevron.right")
        let tap = UITapGestureRecognizer(target: self, action: #selector(ratingCardTapped))
        ratingCardView.addGestureRecognizer(tap)
        ratingCardView.accessibilityTraits = .button
        ratingCardView.isAccessibilityElement = true
    }

    /// Icons for the two buttons, and their widths: "Trailer" keeps its natural size,
    /// "Watch movie" takes the rest of the row. Set in code: Interface Builder can drop
    /// the button configuration's extras when the storyboard is edited.
    private func setUpButtons() {
        watchButton.configuration?.image = UIImage(systemName: "play.fill")
        watchButton.configuration?.imagePadding = 8
        trailerButton.configuration?.image = UIImage(systemName: "film")
        trailerButton.configuration?.imagePadding = 8

        watchButton.setContentHuggingPriority(.defaultLow - 1, for: .horizontal)
        trailerButton.setContentHuggingPriority(.required, for: .horizontal)
        trailerButton.setContentCompressionResistancePriority(.required, for: .horizontal)
    }

    // MARK: - Rendering

    /// Everything the catalog item already has, shown before the request finishes.
    private func showBasicInfo(of item: any MediaItem) {
        titleLabel.text = item.displayTitle
        subtitleLabel.text = subtitle(for: item, length: nil)
        overviewLabel.text = item.overview.isEmpty ? "No overview yet." : item.overview
        votesLabel.text = "TMDB score"
        genresLabel.isHidden = true
        taglineLabel.isHidden = true

        let tier = RatingTier(vote: item.voteAverage)
        scoreLabel.text = item.ratingText
        scoreLabel.textColor = tier.textColor
        badgeView.backgroundColor = tier.color

        let posterURL = TMDB.imageURL(path: item.posterPath, size: .w500)
        posterImageView.kf.setImage(with: posterURL, options: [.transition(.fade(0.2))])
    }

    private func render(_ state: State) {
        loadingView.isHidden = true
        errorView.isHidden = true
        factsCardView.isHidden = true
        buttonRow.isHidden = true
        activityIndicator.stopAnimating()

        switch state {
        case .loading:
            loadingView.isHidden = false
            activityIndicator.startAnimating()

        case .loaded(let details):
            show(details)

        case .failed(let error):
            errorLabel.text = error.message
            errorView.isHidden = false
        }
    }

    private func show(_ details: MediaDetails) {
        guard let item else { return }

        subtitleLabel.text = subtitle(for: item, length: details.lengthText)
        votesLabel.text = details.votesText

        genresLabel.text = details.genresText
        genresLabel.isHidden = details.genresText == nil

        taglineLabel.text = details.taglineText
        taglineLabel.isHidden = details.taglineText == nil

        if !details.overview.isEmpty {
            overviewLabel.text = details.overview
        }

        showFacts(details.facts)

        imdbID = details.imdbID
        trailer = details.trailer
        buttonRow.isHidden = false
        // No trailer on TMDB: "Watch movie" takes the whole row.
        trailerButton.isHidden = details.trailer == nil
    }

    /// Fills the "Details" card: one row per fact, a thin line between rows.
    /// The card stays hidden when TMDB sent none of them.
    private func showFacts(_ facts: [Fact]) {
        factsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (index, fact) in facts.enumerated() {
            if index > 0 {
                factsStack.addArrangedSubview(makeSeparator())
            }
            factsStack.addArrangedSubview(makeFactRow(fact))
        }
        factsCardView.isHidden = facts.isEmpty
    }

    /// "Release date ........ Sep 12, 2024"
    private func makeFactRow(_ fact: Fact) -> UIView {
        let titleLabel = UILabel()
        titleLabel.text = fact.title
        titleLabel.font = .systemFont(ofSize: 15)
        titleLabel.textColor = UIColor(named: "TextPrimary")

        let valueLabel = UILabel()
        valueLabel.text = fact.value
        valueLabel.font = .systemFont(ofSize: 15)
        valueLabel.textColor = UIColor(named: "TextSecondary")
        valueLabel.textAlignment = .right
        valueLabel.numberOfLines = 0
        // The title keeps its width; a long value wraps instead.
        titleLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [titleLabel, valueLabel])
        row.axis = .horizontal
        row.spacing = 16
        row.alignment = .firstBaseline
        row.isLayoutMarginsRelativeArrangement = true
        row.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 14, leading: 16, bottom: 14, trailing: 16)
        return row
    }

    /// A 1-pixel line between rows, inset like iOS table separators.
    private func makeSeparator() -> UIView {
        let line = UIView()
        line.backgroundColor = UIColor(named: "Fill")
        line.heightAnchor.constraint(equalToConstant: 1 / UIScreen.main.scale).isActive = true

        let container = UIView()
        container.addSubview(line)
        line.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            line.topAnchor.constraint(equalTo: container.topAnchor),
            line.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            line.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            line.trailingAnchor.constraint(equalTo: container.trailingAnchor)
        ])
        return container
    }

    /// "2024 · Movie · 2h 10m". The length is added once the details have loaded.
    private func subtitle(for item: any MediaItem, length: String?) -> String {
        [item.releaseYear, item.kind.itemTitle, length]
            .compactMap { $0 }
            .joined(separator: " · ")
    }

    /// The rating card. nil means the item was never rated:
    /// "Rate this movie" → "7 / 10 · Watched" with "Recommended · tap to edit" under it.
    private func showUserRating(_ rating: UserRating?) {
        guard let rating else {
            rateIconView.image = UIImage(systemName: "star")
            rateIconView.tintColor = UIColor(named: "TextPrimary")
            rateTitleLabel.text = "Rate this \(item?.kind.itemTitle.lowercased() ?? "movie")"
            rateSubtitleLabel.text = "Add a score, status and a note"
            ratingCardView.accessibilityLabel = rateTitleLabel.text
            return
        }

        rateIconView.image = UIImage(systemName: "star.fill")
        rateIconView.tintColor = .systemYellow
        rateTitleLabel.text = rating.hasScore
            ? "\(rating.score) / 10 · \(rating.status.title)"
            : rating.status.title
        rateSubtitleLabel.text = rating.recommends ? "Recommended · tap to edit" : "Tap to edit"
        ratingCardView.accessibilityLabel = "Your rating: \(rating.summary). Tap to edit"
    }
}

// MARK: - RateViewControllerDelegate

/// The Rate form sends its answer here: this screen saves it and redraws the card.
extension DetailViewController: RateViewControllerDelegate {

    func rateViewController(_ controller: RateViewController, didSave rating: UserRating) {
        guard let item else { return }
        ratingStore.save(rating, for: item)
        showUserRating(rating)
    }

    func rateViewControllerDidRemoveRating(_ controller: RateViewController) {
        guard let item else { return }
        ratingStore.removeRating(for: item)
        showUserRating(nil)
    }
}
