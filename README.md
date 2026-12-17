# Movietime

Browse popular movies and TV series from TMDB, read the details and keep your own ratings.

**Team:** Yerassyl (EraEKV) — partner A · *your name* — partner B

## API

[The Movie Database (TMDB) API v3](https://developer.themoviedb.org/docs/getting-started)

Endpoints used:

| Endpoint | Screen |
|---|---|
| `GET /movie/popular`, `GET /tv/popular` | Catalog |
| `GET /search/movie`, `GET /search/tv` | Catalog search |
| `GET /movie/{id}`, `GET /tv/{id}` | Detail |
| `https://image.tmdb.org/t/p/{size}{path}` | Posters |

## Running the app

The TMDB token is not in the repository.

1. Copy `Config/Secrets.example.xcconfig` to `Config/Secrets.xcconfig` (git-ignored).
2. Paste your **API Read Access Token** (starts with `eyJ`) from
   [themoviedb.org/settings/api](https://www.themoviedb.org/settings/api).
3. Open `movietime.xcodeproj` and run on an iPhone simulator (iOS 16+).

`Base.xcconfig` includes `Secrets.xcconfig`, `Info.plist` reads `$(TMDB_ACCESS_TOKEN)`,
and `TMDB.accessToken` reads it from the bundle. Without a token the app shows an error
instead of crashing.

## Screenshots

| Catalog | Loading | Error |
|---|---|---|
| ![Catalog](docs/screenshots/catalog.png) | ![Loading](docs/screenshots/loading.png) | ![Error](docs/screenshots/error.png) |

| Search | Detail | Rate |
|---|---|---|
| ![Search](docs/screenshots/search.png) | ![Detail](docs/screenshots/detail.png) | ![Rate](docs/screenshots/rate.png) |

## Screens

1. **Catalog**: grid of posters (UICollectionView, custom `PosterCell`), search,
   Movies / Series switch, loading, empty and error states.
2. **Detail**: pushed from a poster. Poster, title, year, length, TMDB score, genres,
   tagline, overview, status and the user's own rating. Loads full details from TMDB,
   with its own loading and error states.
3. **Rate**: modal form: status (UISegmentedControl), score 1–10 (UISlider),
   "I'd recommend it" (UISwitch), note (UITextField). Sends the rating back to Detail
   through `RateViewControllerDelegate`; ratings are kept in `RatingStore` (UserDefaults).

## Swift packages

| Package | Why |
|---|---|
| [Kingfisher](https://github.com/onevcat/Kingfisher) | Downloads and caches posters, and cancels a download when a cell is reused, so no wrong poster appears after scrolling. |

## Who owns what

**Partner A — foundation and Catalog**
- Project setup, SPM (Kingfisher), colours, app icon, launch screen
- Networking: `TMDBClient` (URLSession), `Endpoint` enum, `APIError`, models with `CodingKeys`
- Catalog: collection view with a custom cell, search, Movies / Series switch, loading and error states

**Partner B — Detail and Rate**
- Detail: scroll view with all the info, loading of `MediaDetails`
- Rate: modal form, custom `RateViewControllerDelegate` protocol that sends the rating back
- `RatingStore` (UserDefaults + Codable), README
