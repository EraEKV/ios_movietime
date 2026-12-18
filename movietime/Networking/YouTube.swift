//
//  YouTube.swift
//  movietime
//

import Foundation

/// Builds the request the trailer player loads.
enum YouTube {

    /// YouTube refuses to play embeds that come without a `Referer` (error 153),
    /// and a web view in an app sends none. Their docs ask apps to send
    /// "https://<bundle id>" instead, so the player knows which app it is in.
    static func playerRequest(for video: Video) -> URLRequest? {
        guard let url = video.youTubeEmbedURL else { return nil }
        var request = URLRequest(url: url)
        let bundleID = Bundle.main.bundleIdentifier ?? "movietime"
        request.setValue("https://\(bundleID.lowercased())", forHTTPHeaderField: "Referer")
        return request
    }
}
