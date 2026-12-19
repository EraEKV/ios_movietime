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
    /// Ten star buttons, tagged 1...10 in the storyboard: a star's tag is the score it gives.
    @IBOutlet private var starButtons: [UIButton]!
    @IBOutlet private weak var noteTextField: UITextField!
    @IBOutlet private weak var recommendSwitch: UISwitch!
    @IBOutlet private weak var removeButton: UIButton!

    // MARK: - Input (set by DetailViewController before the form is shown)

    weak var delegate: RateViewControllerDelegate?
    var itemTitle: String?
    /// nil when the item has not been rated yet: the form starts from `UserRating.initial`.
    var existingRating: UserRating?

    /// The score the stars show right now, 1...10.
    private var score = UserRating.initial.score

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        // Save is a filled UIButton (set in Rate.storyboard). On iOS 26 the bar puts
        // its glass behind it and tints the title, so the button's own look is kept.
        if #available(iOS 26.0, *) {
            navigationItem.rightBarButtonItem?.hidesSharedBackground = true
        }
        itemTitleLabel.text = itemTitle
        fill(with: existingRating ?? .initial)
        removeButton.isHidden = existingRating == nil
    }

    // MARK: - Actions

    @IBAction private func cancelTapped(_ sender: UIBarButtonItem) {
        dismiss(animated: true)
    }

    @IBAction private func saveTapped(_ sender: UIButton) {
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

    /// Tapping the 7th star gives 7/10: every star up to it lights up.
    @IBAction private func starTapped(_ sender: UIButton) {
        score = sender.tag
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
            score: score,
            recommends: recommendSwitch.isOn,
            note: (noteTextField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    private func fill(with rating: UserRating) {
        statusControl.selectedSegmentIndex = rating.status.rawValue
        score = rating.score
        recommendSwitch.isOn = rating.recommends
        noteTextField.text = rating.note
        updateScoreRow()
    }

    /// Fills the stars up to the score. "Want to watch" has nothing to score yet,
    /// so the stars are turned off.
    private func updateScoreRow() {
        let rating = currentRating
        for star in starButtons {
            let isFilled = rating.hasScore && star.tag <= rating.score
            star.setImage(UIImage(systemName: isFilled ? "star.fill" : "star"), for: .normal)
            star.isEnabled = rating.hasScore
            star.accessibilityLabel = "\(star.tag) of 10"
            star.accessibilityTraits = isFilled ? [.button, .selected] : .button
        }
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
