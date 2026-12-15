//
//  CatalogViewController.swift
//  movietime
//

import UIKit

/// Screen 1: grid of movies or series from TMDB, with search.
final class CatalogViewController: UIViewController {

    /// What the screen shows. Every change goes through `render(_:)`.
    private enum State {
        case loading
        case loaded([any MediaItem])
        case empty(query: String)
        case failed(APIError)
    }

    // MARK: - Outlets

    @IBOutlet private weak var searchBar: UISearchBar!
    @IBOutlet private weak var kindControl: UISegmentedControl!
    @IBOutlet private weak var collectionView: UICollectionView!

    @IBOutlet private weak var loadingView: UIStackView!
    @IBOutlet private weak var activityIndicator: UIActivityIndicatorView!
    @IBOutlet private weak var loadingLabel: UILabel!

    @IBOutlet private weak var messageView: UIStackView!
    @IBOutlet private weak var messageImageView: UIImageView!
    @IBOutlet private weak var messageTitleLabel: UILabel!
    @IBOutlet private weak var messageLabel: UILabel!
    @IBOutlet private weak var retryButton: UIButton!

    // MARK: - Properties

    /// Segue from a cell to DetailViewController, set in Catalog.storyboard.
    private let showDetailSegue = "showDetail"

    private let client = TMDBClient()
    private var items: [any MediaItem] = []

    /// Grows with every request; an answer for an older request is ignored,
    /// so a slow response can't overwrite a newer one.
    private var latestRequestID = 0

    /// Grid of 3 columns; the rest (insets, spacing) is set in the storyboard.
    private let columns: CGFloat = 3
    /// Title + subtitle under the poster.
    private let captionHeight: CGFloat = 44

    /// Segment order in the storyboard matches MediaKind.allCases: Movies, Series.
    private var selectedKind: MediaKind {
        let kinds = MediaKind.allCases
        return kinds.indices.contains(kindControl.selectedSegmentIndex)
            ? kinds[kindControl.selectedSegmentIndex]
            : .movie
    }

    private var currentQuery: String {
        (searchBar.text ?? "").trimmingCharacters(in: .whitespaces)
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        loadItems()
    }

    /// The screen draws its own "Movietime" heading, so the bar is hidden here
    /// and shown again for the detail screen. With the bar's large title the
    /// heading was drawn over the detail screen during the swipe back (iOS 26).
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    // MARK: - Navigation

    /// Passes the tapped item forward to the detail screen.
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard segue.identifier == showDetailSegue,
              let detail = segue.destination as? DetailViewController,
              let cell = sender as? UICollectionViewCell,
              let indexPath = collectionView.indexPath(for: cell) else {
            return
        }
        detail.item = items[indexPath.item]
    }

    // MARK: - Actions

    @IBAction private func kindChanged(_ sender: UISegmentedControl) {
        loadItems()
    }

    @IBAction private func retryTapped(_ sender: UIButton) {
        loadItems()
    }

    // MARK: - Data

    /// Popular items when the search field is empty, search results otherwise.
    private func loadItems() {
        render(.loading)
        latestRequestID += 1
        let requestID = latestRequestID
        let query = currentQuery

        let completion: (Result<[any MediaItem], APIError>) -> Void = { [weak self] result in
            guard let self, requestID == self.latestRequestID else { return }
            self.handle(result, query: query)
        }

        if query.isEmpty {
            client.fetchPopular(kind: selectedKind, completion: completion)
        } else {
            client.search(query, kind: selectedKind, completion: completion)
        }
    }

    private func handle(_ result: Result<[any MediaItem], APIError>, query: String) {
        switch result {
        case .success(let items) where items.isEmpty:
            render(.empty(query: query))
        case .success(let items):
            render(.loaded(items))
        case .failure(let error):
            render(.failed(error))
        }
    }

    // MARK: - Rendering

    private func render(_ state: State) {
        loadingView.isHidden = true
        messageView.isHidden = true
        collectionView.isHidden = true
        activityIndicator.stopAnimating()

        switch state {
        case .loading:
            loadingLabel.text = "Loading \(selectedKind.title.lowercased())…"
            loadingView.isHidden = false
            activityIndicator.startAnimating()

        case .loaded(let items):
            self.items = items
            collectionView.reloadData()
            collectionView.isHidden = false
            scrollToTop()

        case .empty(let query):
            showMessage(
                symbol: "magnifyingglass",
                title: "Nothing found",
                text: "No \(selectedKind.title.lowercased()) match “\(query)”.",
                showsRetry: false
            )

        case .failed(let error):
            showMessage(
                symbol: "wifi.slash",
                title: "Couldn’t load \(selectedKind.title.lowercased())",
                text: error.message,
                showsRetry: true
            )
        }
    }

    private func showMessage(symbol: String, title: String, text: String, showsRetry: Bool) {
        messageImageView.image = UIImage(systemName: symbol)
        messageTitleLabel.text = title
        messageLabel.text = text
        retryButton.isHidden = !showsRetry
        messageView.isHidden = false
    }

    private func scrollToTop() {
        guard !items.isEmpty else { return }
        collectionView.scrollToItem(at: IndexPath(item: 0, section: 0), at: .top, animated: false)
    }
}

// MARK: - UISearchBarDelegate

extension CatalogViewController: UISearchBarDelegate {

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
        loadItems()
    }

    /// The clear (x) button empties the field: go back to popular items.
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        if searchText.isEmpty {
            loadItems()
        }
    }
}

// MARK: - UICollectionViewDataSource

extension CatalogViewController: UICollectionViewDataSource {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        items.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        // Force cast is safe: the storyboard registers PosterCell under this identifier.
        let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: PosterCell.reuseIdentifier,
            for: indexPath
        ) as! PosterCell
        cell.configure(with: items[indexPath.item])
        return cell
    }
}

// MARK: - UICollectionViewDelegateFlowLayout

extension CatalogViewController: UICollectionViewDelegateFlowLayout {

    /// Width splits the row into equal columns; the poster is 2:3, the caption sits under it.
    func collectionView(
        _ collectionView: UICollectionView,
        layout collectionViewLayout: UICollectionViewLayout,
        sizeForItemAt indexPath: IndexPath
    ) -> CGSize {
        guard let layout = collectionViewLayout as? UICollectionViewFlowLayout else {
            return .zero
        }
        let insets = layout.sectionInset.left + layout.sectionInset.right
        let spacing = layout.minimumInteritemSpacing * (columns - 1)
        let width = floor((collectionView.bounds.width - insets - spacing) / columns)
        return CGSize(width: width, height: width * 1.5 + captionHeight)
    }
}
