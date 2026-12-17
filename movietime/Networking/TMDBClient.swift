//
//  TMDBClient.swift
//  movietime
//

import Foundation

/// Loads data from TMDB. View controllers only call the public methods
/// and get a Result back on the main thread — they never touch URLSession.
struct TMDBClient {
    private let session: URLSession

    /// Shared by every client. Gives up after 15 s instead of the default 60 s,
    /// so on a bad network the user sees the error screen instead of a spinner.
    private static let defaultSession: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 15
        return URLSession(configuration: configuration)
    }()

    init(session: URLSession = TMDBClient.defaultSession) {
        self.session = session
    }

    // MARK: - Public API

    func fetchPopular(
        kind: MediaKind,
        page: Int = 1,
        completion: @escaping (Result<[any MediaItem], APIError>) -> Void
    ) {
        fetchList(.popular(kind, page: page), kind: kind, completion: completion)
    }

    func search(
        _ query: String,
        kind: MediaKind,
        page: Int = 1,
        completion: @escaping (Result<[any MediaItem], APIError>) -> Void
    ) {
        fetchList(.search(kind, query: query, page: page), kind: kind, completion: completion)
    }

    /// Full info for the detail screen: /movie/{id} or /tv/{id}.
    func fetchDetails(
        kind: MediaKind,
        id: Int,
        completion: @escaping (Result<MediaDetails, APIError>) -> Void
    ) {
        request(.details(kind, id: id), as: MediaDetails.self, completion: completion)
    }

    // MARK: - Private

    /// Movies and series come back as different JSON, so the kind picks the type to decode.
    private func fetchList(
        _ endpoint: Endpoint,
        kind: MediaKind,
        completion: @escaping (Result<[any MediaItem], APIError>) -> Void
    ) {
        switch kind {
        case .movie:
            request(endpoint, as: PagedResponse<Movie>.self) { result in
                completion(result.map { $0.results })
            }
        case .series:
            request(endpoint, as: PagedResponse<Series>.self) { result in
                completion(result.map { $0.results })
            }
        }
    }

    /// The one place that talks to URLSession. Decodes any Decodable type
    /// and always calls `completion` on the main thread, so the UI can update directly.
    private func request<T: Decodable>(
        _ endpoint: Endpoint,
        as type: T.Type,
        completion: @escaping (Result<T, APIError>) -> Void
    ) {
        guard let token = TMDB.accessToken else {
            completion(.failure(.missingToken))
            return
        }
        guard let url = endpoint.url else {
            completion(.failure(.invalidURL))
            return
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")

        let task = session.dataTask(with: urlRequest) { data, response, error in
            let result = Self.decode(T.self, data: data, response: response, error: error)
            DispatchQueue.main.async {
                completion(result)
            }
        }
        task.resume()
    }

    private static func decode<T: Decodable>(
        _ type: T.Type,
        data: Data?,
        response: URLResponse?,
        error: Error?
    ) -> Result<T, APIError> {
        if let error {
            return .failure(.network(error))
        }
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            return .failure(.badStatus(http.statusCode))
        }
        guard let data else {
            return .failure(.invalidURL)
        }
        do {
            return .success(try JSONDecoder().decode(T.self, from: data))
        } catch {
            return .failure(.decoding(error))
        }
    }
}
