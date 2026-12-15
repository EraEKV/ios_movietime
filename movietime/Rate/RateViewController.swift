//
//  RateViewController.swift
//  movietime
//

import UIKit

/// Screen 3: modal form where the user rates an item.
/// Stub for now — the form and the delegate that sends the rating
/// back to DetailViewController are built by partner B.
final class RateViewController: UIViewController {

    // MARK: - Actions

    @IBAction private func cancelTapped(_ sender: UIBarButtonItem) {
        dismiss(animated: true)
    }

    @IBAction private func saveTapped(_ sender: UIBarButtonItem) {
        dismiss(animated: true)
    }
}
