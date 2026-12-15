//
//  CatalogViewController.swift
//  movietime
//

import UIKit

/// Screen 1: grid of popular movies loaded from TMDB.
final class CatalogViewController: UIViewController {

    // MARK: - Outlets

    @IBOutlet private weak var collectionView: UICollectionView!

    // MARK: - Properties

    /// Segue from a cell to DetailViewController, set in Catalog.storyboard.
    private let showDetailSegue = "showDetail"

    private let client = TMDBClient()
    private var items: [any MediaItem] = []

    /// Grid of 3 columns; the rest (insets, spacing) is set in the storyboard.
    private let columns: CGFloat = 3
    /// Title + subtitle under the poster.
    private let captionHeight: CGFloat = 44

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        loadItems()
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

    // MARK: - Data

    private func loadItems() {
        client.fetchPopular(kind: .movie) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let items):
                self.items = items
                self.collectionView.reloadData()
            case .failure:
                self.items = []
                self.collectionView.reloadData()
            }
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
