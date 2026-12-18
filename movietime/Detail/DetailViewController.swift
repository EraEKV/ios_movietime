//
//  DetailViewController.swift
//  movietime
//

import Kingfisher
import UIKit
import WebKit

/// Screen 2: full info about one movie or series, and the user's own rating.
///
/// What the catalog already knows (title, poster, score, overview) is shown at once;
/// the rest (genres, length, tagline, status) is loaded from TMDB.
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

    @IBOutlet private weak var trailerView: UIStackView!
    @IBOutlet private weak var trailerHeaderLabel: UILabel!
    @IBOutlet private weak var trailerWebView: WKWebView!

    @IBOutlet private weak var watchButton: UIButton!

    @IBOutlet private weak var ratingCardView: UIView!
    @IBOutlet private weak var ratingSummaryLabel: UILabel!
    @IBOutlet private weak var ratingNoteLabel: UILabel!
    @IBOutlet private weak var rateButton: UIButton!

    @IBOutlet private weak var loadingView: UIStackView!
    @IBOutlet private weak var activityIndicator: UIActivityIndicatorView!
    @IBOutlet private weak var errorView: UIStackView!
    @IBOutlet private weak var errorLabel: UILabel!
    @IBOutlet private weak var factsLabel: UILabel!

    // MARK: - Properties

    /// Set by CatalogViewController in prepare(for:sender:) before the push.
    var item: (any MediaItem)?

    /// Segue from the Rate button to the Rate form, set in Detail.storyboard.
    private let showRateSegue = "showRate"

    private let client = TMDBClient()
    private let ratingStore = RatingStore()

    /// The item's IMDb id, kept from the loaded details so the "Watch" button can use it
    /// to look up the Kinopoisk id. nil until the details arrive.
    private var imdbID: String?

    /// True while the player is being set up or shown, so a second tap does nothing.
    private var isWatching = false

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        posterImageView.layer.cornerRadius = 10
        badgeView.layer.cornerRadius = 6
        ratingCardView.layer.cornerRadius = 12
        trailerWebView.layer.cornerRadius = 12
        trailerWebView.clipsToBounds = true
        // The player fits the view; scrolling it would fight with the page's own scroll.
        trailerWebView.scrollView.isScrollEnabled = false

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
        factsLabel.isHidden = true
        trailerView.isHidden = true
        watchButton.isHidden = true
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

        factsLabel.text = details.factsText
        factsLabel.isHidden = details.factsText == nil

        imdbID = details.imdbID
        showTrailer(details.trailer)

        // The "Watch" button appears once the details are in; the player itself is only
        // fetched when it is tapped.
        isWatching = false
        watchButton.isHidden = false
        setWatchButtonTitle("Watch")
        watchButton.isEnabled = true
    }

    /// Loads the YouTube player into the "Trailer" section, or keeps it hidden
    /// when TMDB has no trailer for this item.
    private func showTrailer(_ trailer: Video?) {
        guard let trailer, let request = YouTube.playerRequest(for: trailer) else { return }
        trailerView.isHidden = false
        trailerHeaderLabel.text = "Trailer"
        trailerWebView.load(request)
    }

    // MARK: - Watch

    /// "Watch" tapped: finds the Kinopoisk id (API by IMDb id, then Wikidata), and when
    /// there is one, plays the full movie in place of the trailer. The button shows the
    /// progress and, if nothing is found, says so instead.
    @IBAction private func watchTapped(_ sender: UIButton) {
        guard let item, !isWatching else { return }
        isWatching = true
        watchButton.isEnabled = false
        setWatchButtonTitle("Searching…")

        Kinopoisk.findID(kind: item.kind, tmdbID: item.id, imdbID: imdbID) { [weak self] kpId in
            guard let self,
                  // The screen may have moved on to another item by the time this returns.
                  self.item?.id == item.id, self.item?.kind == item.kind else {
                return
            }
            guard let kpId, let url = Kinopoisk.playerURL(kpId: kpId) else {
                // Nothing found: let the user try again later.
                self.isWatching = false
                self.watchButton.isEnabled = true
                self.setWatchButtonTitle("Not available")
                return
            }
            self.playMovie(at: url)
        }
    }

    /// Swaps the trailer section over to the full-movie player and hides the button.
    private func playMovie(at url: URL) {
        trailerView.isHidden = false
        trailerHeaderLabel.text = "Watch"
        trailerWebView.load(URLRequest(url: url))
        watchButton.isHidden = true
    }

    private func setWatchButtonTitle(_ title: String) {
        watchButton.configuration?.title = title
    }

    /// "2024 · Movie · 2h 10m". The length is added once the details have loaded.
    private func subtitle(for item: any MediaItem, length: String?) -> String {
        [item.releaseYear, item.kind.itemTitle, length]
            .compactMap { $0 }
            .joined(separator: " · ")
    }

    /// The "Your rating" card. nil means the item was never rated.
    private func showUserRating(_ rating: UserRating?) {
        guard let rating else {
            ratingSummaryLabel.text = "Not rated yet"
            ratingNoteLabel.isHidden = true
            rateButton.configuration?.title = "Rate"
            return
        }
        ratingSummaryLabel.text = rating.summary
        ratingNoteLabel.text = rating.note
        ratingNoteLabel.isHidden = rating.note.isEmpty
        rateButton.configuration?.title = "Edit rating"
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
