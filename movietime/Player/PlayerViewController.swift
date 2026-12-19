//
//  PlayerViewController.swift
//  movietime
//

import UIKit
import WebKit

/// A full-screen player for a trailer or the full movie, opened from the detail screen.
///
/// It only hosts a web player (the YouTube embed or the Kinopoisk iframe); the player
/// brings its own play / pause / seek controls. Those players don't report their position
/// to the app, so this screen has no progress bar of its own.
///
/// Built in code rather than in a storyboard: it is one web view and a header.
final class PlayerViewController: UIViewController {

    private let request: URLRequest
    private let playerTitle: String
    private let playerSubtitle: String?

    private lazy var webView: WKWebView = {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        // The player fits the screen; scrolling would only move it around.
        webView.scrollView.isScrollEnabled = false
        return webView
    }()

    /// - Parameters:
    ///   - request: what the web view loads (`YouTube.playerRequest` or the Kinopoisk player URL).
    ///   - title: the movie's name, shown in the header.
    ///   - subtitle: "Trailer" or "Full movie".
    init(request: URLRequest, title: String, subtitle: String?) {
        self.request = request
        self.playerTitle = title
        self.playerSubtitle = subtitle
        super.init(nibName: nil, bundle: nil)
        // Full screen: it can only be closed with the × button, never by an accidental swipe.
        modalPresentationStyle = .fullScreen
    }

    required init?(coder: NSCoder) {
        fatalError("PlayerViewController is created in code, not from a storyboard")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        layoutViews()
        webView.load(request)
    }

    override var preferredStatusBarStyle: UIStatusBarStyle {
        .lightContent
    }

    // MARK: - Layout

    private func layoutViews() {
        let header = makeHeader()
        view.addSubview(header)
        view.addSubview(webView)

        // The video is a 16:9 strip in the middle of the screen, black above and below,
        // so the player shows the whole frame instead of a cropped one.
        // The player's own ⛶ button makes it full screen.
        let safe = view.safeAreaLayoutGuide
        let centered = webView.centerYAnchor.constraint(equalTo: safe.centerYAnchor)
        centered.priority = .defaultHigh
        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: safe.topAnchor, constant: 8),
            header.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 16),
            header.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -16),

            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.heightAnchor.constraint(equalTo: webView.widthAnchor, multiplier: 9.0 / 16.0),
            webView.topAnchor.constraint(greaterThanOrEqualTo: header.bottomAnchor, constant: 16),
            centered
        ])
    }

    /// × on the left, the title and "Trailer" / "Full movie" next to it.
    private func makeHeader() -> UIView {
        var closeConfiguration = UIButton.Configuration.gray()
        closeConfiguration.image = UIImage(systemName: "xmark")
        closeConfiguration.cornerStyle = .capsule
        closeConfiguration.baseForegroundColor = .white
        let closeButton = UIButton(configuration: closeConfiguration)
        closeButton.accessibilityLabel = "Close"
        closeButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        NSLayoutConstraint.activate([
            closeButton.widthAnchor.constraint(equalToConstant: 40),
            closeButton.heightAnchor.constraint(equalToConstant: 40)
        ])

        let titleLabel = UILabel()
        titleLabel.text = playerTitle
        titleLabel.font = .systemFont(ofSize: 17, weight: .semibold)
        titleLabel.textColor = .white
        titleLabel.numberOfLines = 1

        let subtitleLabel = UILabel()
        subtitleLabel.text = playerSubtitle
        subtitleLabel.font = .systemFont(ofSize: 13)
        subtitleLabel.textColor = UIColor(white: 1, alpha: 0.6)
        subtitleLabel.isHidden = playerSubtitle == nil

        let titles = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        titles.axis = .vertical
        titles.spacing = 2

        let header = UIStackView(arrangedSubviews: [closeButton, titles])
        header.axis = .horizontal
        header.alignment = .center
        header.spacing = 12
        header.translatesAutoresizingMaskIntoConstraints = false
        return header
    }

    // MARK: - Actions

    @objc private func closeTapped() {
        // Stop the video before leaving, so its sound doesn't keep playing during the animation.
        webView.loadHTMLString("", baseURL: nil)
        dismiss(animated: true)
    }
}
