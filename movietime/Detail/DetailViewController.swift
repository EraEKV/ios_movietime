//
//  DetailViewController.swift
//  movietime
//

import UIKit

/// Screen 2: full info about one movie or series.
/// Stub for now — the full screen is built by partner B.
final class DetailViewController: UIViewController {

    // MARK: - Outlets

    @IBOutlet private weak var overviewLabel: UILabel!

    // MARK: - Properties

    /// Set by CatalogViewController in prepare(for:sender:) before the push.
    var item: (any MediaItem)?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = item?.displayTitle
        overviewLabel.text = item?.overview
    }
}
