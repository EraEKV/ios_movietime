//
//  RateViewController.swift
//  movietime
//

import UIKit

/// How the Rate form sends its result back to the screen that opened it.
///
/// `AnyObject` limits it to classes, so `delegate` below can be `weak`:
/// the detail screen owns the form while it is shown, and a weak link back
/// means the two never keep each other alive (no retain cycle).
protocol RateViewControllerDelegate: AnyObject {
    func rateViewController(_ controller: RateViewController, didSave rating: UserRating)
    func rateViewControllerDidRemoveRating(_ controller: RateViewController)
}

/// Screen 3: modal form where the user rates a movie or series.
/// It only collects the answer; saving it is the delegate's job.
final class RateViewController: UIViewController {

    // MARK: - Outlets

    @IBOutlet private weak var itemTitleLabel: UILabel!
    @IBOutlet private weak var statusControl: UISegmentedControl!
    @IBOutlet private weak var scoreValueLabel: UILabel!
    @IBOutlet private weak var scoreSlider: UISlider!
    @IBOutlet private weak var noteTextField: UITextField!
    @IBOutlet private weak var recommendSwitch: UISwitch!
    @IBOutlet private weak var removeButton: UIButton!

    // MARK: - Input (set by DetailViewController before the form is shown)

    weak var delegate: RateViewControllerDelegate?
    var itemTitle: String?
    /// nil when the item has not been rated yet: the form starts from `UserRating.initial`.
    var existingRating: UserRating?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        itemTitleLabel.text = itemTitle
        fill(with: existingRating ?? .initial)
        removeButton.isHidden = existingRating == nil
    }

    // MARK: - Actions

    @IBAction private func cancelTapped(_ sender: UIBarButtonItem) {
        dismiss(animated: true)
    }

    @IBAction private func saveTapped(_ sender: UIBarButtonItem) {
        delegate?.rateViewController(self, didSave: currentRating)
        dismiss(animated: true)
    }

    @IBAction private func removeTapped(_ sender: UIButton) {
        delegate?.rateViewControllerDidRemoveRating(self)
        dismiss(animated: true)
    }

    @IBAction private func statusChanged(_ sender: UISegmentedControl) {
        updateScoreRow()
    }

    /// The slider moves smoothly; snap it to whole points 1...10.
    @IBAction private func scoreChanged(_ sender: UISlider) {
        sender.value = sender.value.rounded()
        updateScoreRow()
    }

    // MARK: - Form

    private var selectedStatus: WatchStatus {
        WatchStatus(rawValue: statusControl.selectedSegmentIndex) ?? .watched
    }

    /// What the form shows right now, as a model value.
    private var currentRating: UserRating {
        UserRating(
            status: selectedStatus,
            score: Int(scoreSlider.value),
            recommends: recommendSwitch.isOn,
            note: (noteTextField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    private func fill(with rating: UserRating) {
        statusControl.selectedSegmentIndex = rating.status.rawValue
        scoreSlider.value = Float(rating.score)
        recommendSwitch.isOn = rating.recommends
        noteTextField.text = rating.note
        updateScoreRow()
    }

    /// "Want to watch" has nothing to score yet, so the slider is turned off.
    private func updateScoreRow() {
        let rating = currentRating
        scoreSlider.isEnabled = rating.hasScore
        scoreValueLabel.text = rating.hasScore ? rating.scoreText : "—"
    }
}

// MARK: - UITextFieldDelegate

extension RateViewController: UITextFieldDelegate {

    /// Return key hides the keyboard.
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}
