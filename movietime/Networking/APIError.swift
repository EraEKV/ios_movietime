//
//  APIError.swift
//  movietime
//

import Foundation

enum APIError: Error {
    case missingToken
    case invalidURL
    case network(Error)
    case badStatus(Int)
    case decoding(Error)

    /// Text for the error state on screen.
    var message: String {
        switch self {
        case .missingToken:
            return "TMDB access token is missing. Add it to Config/Secrets.xcconfig."
        case .invalidURL:
            return "Something went wrong with the request."
        case .network:
            return "Check your internet connection and try again."
        case .badStatus(let code):
            return "The server answered with error \(code). Try again later."
        case .decoding:
            return "Couldn’t read the server’s answer."
        }
    }
}
