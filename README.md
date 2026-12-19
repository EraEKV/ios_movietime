# Movietime

Browse popular movies and TV series from TMDB, read the details, watch trailers and keep your own ratings.

**Team:** Yerassyl (EraEKV) — partner A · meshitbeks — partner B

## API

[The Movie Database (TMDB) API v3](https://developer.themoviedb.org/docs/getting-started)

| Request | Used for |
|---|---|
| `GET /movie/popular`, `GET /tv/popular` | Catalog |
| `GET /search/movie`, `GET /search/tv` | Catalog search |
| `GET /movie/{id}`, `GET /tv/{id}` with `append_to_response=videos,external_ids` | Detail: full info, trailers and the IMDb id in one request |
| `https://image.tmdb.org/t/p/{size}{path}` | Posters |

The "Watch movie" button also uses the [kinopoisk.dev API](https://kinopoisk.dev/) (with
[Wikidata](https://query.wikidata.org/) as a fallback) to find a title's Kinopoisk id.

## Running the app

Keys are not in the repository.

1. Copy `Config/Secrets.example.xcconfig` to `Config/Secrets.xcconfig` (git-ignored).
2. Paste your TMDB **API Read Access Token** (starts with `eyJ`) from
   [themoviedb.org/settings/api](https://www.themoviedb.org/settings/api).
3. Optional: paste a Kinopoisk API key from [kinopoisk.dev](https://kinopoisk.dev/).
   Without it the app falls back to Wikidata.
4. Open `movietime.xcodeproj` and run on an iPhone simulator (iOS 16+).

`Base.xcconfig` includes `Secrets.xcconfig`, `Info.plist` reads the keys as build settings,
and the app reads them from the bundle. Without a TMDB token the app shows an error screen
instead of crashing.

## Screenshots

| Catalog | Loading | Error |
|---|---|---|
| ![Catalog](docs/screenshots/catalog.png) | ![Loading](docs/screenshots/loading.png) | ![Error](docs/screenshots/error.png) |

| Search | Detail | Rate |
|---|---|---|
| ![Search](docs/screenshots/search.png) | ![Detail](docs/screenshots/detail.png) | ![Rate](docs/screenshots/rate.png) |

| Trailer |
|---|
| ![Trailer](docs/screenshots/trailer.png) |

## Screens

1. **Catalog** — grid of posters (UICollectionView with a custom `PosterCell`), search,
   Movies / Series switch, loading, empty and error states.
2. **Detail** — pushed from a poster. Poster, title, year, length, TMDB score, genres,
   tagline, overview, a "Details" card (release date, status, language…) and the user's
   own rating. Loads the full details from TMDB, with its own loading and error states.
   "Trailer" plays the YouTube trailer, "Watch movie" opens the movie player.
3. **Rate** — modal form: status (UISegmentedControl), score 1–10 (ten star buttons),
   "I'd recommend it" (UISwitch), note (UITextField). Sends the rating back to Detail
   through the custom `RateViewControllerDelegate` protocol.
4. **Player** — full-screen `WKWebView` for the trailer or the movie, opened modally from Detail.

Ratings are kept between launches in `RatingStore` (UserDefaults + Codable).

## Swift packages

| Package | Why |
|---|---|
| [Kingfisher](https://github.com/onevcat/Kingfisher) | Downloads and caches posters, and cancels a download when a cell is reused, so no wrong poster appears after scrolling. |

## Project structure

| Folder | What is inside |
|---|---|
| `Networking` | `TMDBClient` (URLSession), `Endpoint`, `APIError`, `TMDB`, `YouTube`, `Kinopoisk` |
| `Models` | `Movie`, `Series`, `MediaItem` protocol, `MediaDetails`, `Video`, `UserRating`, `RatingTier` |
| `Storage` | `RatingStore` |
| `Catalog`, `Detail`, `Rate`, `Player` | One folder per screen: view controller + storyboard |

## Who owns what

**Partner A — Yerassyl (EraEKV): foundation and Catalog**
- Project setup, SPM (Kingfisher), colours, app icon, launch screen
- Networking: `TMDBClient` on URLSession, `Endpoint` enum, `APIError`, models with `CodingKeys`
- Catalog: collection view with a custom cell, search, Movies / Series switch, loading and error states
- Player: YouTube trailer, Kinopoisk lookup and `PlayerViewController`

**Partner B — meshitbeks: Detail and Rate**
- Detail: scroll view with all the info, loading of `MediaDetails`, loading and error states
- Rate: modal form and the custom `RateViewControllerDelegate` protocol that sends the rating back
- `RatingStore` (UserDefaults + Codable), README
