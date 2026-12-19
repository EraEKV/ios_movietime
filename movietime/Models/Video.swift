//
//  Video.swift
//  movietime
//

import Foundation

/// One video TMDB knows about: a trailer, teaser, clip… Only YouTube ones are played.
struct Video: Decodable {
    let key: String
    let site: String
    let type: String
    let official: Bool?
}

/// The "videos" block that `append_to_response=videos` adds to /movie/{id} and /tv/{id}.
struct VideoList: Decodable {
    let results: [Video]
}

extension Video {

    /// The YouTube player page for this video. `playsinline=1` keeps it inside the
    /// detail screen instead of jumping to full screen right away.
    var youTubeEmbedURL: URL? {
        URL(string: "https://www.youtube.com/embed/\(key)?playsinline=1&rel=0")
    }
}
