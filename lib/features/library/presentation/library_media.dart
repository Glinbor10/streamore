import 'package:streamora/features/catalog/domain/media.dart';
import 'package:streamora/features/library/domain/library_item.dart';

/// Cover data resolved from the catalog already loaded for the app.
class LibraryCover {
  /// Creates cover data for one saved title.
  const new(this.title, this.imageUrl);

  /// Title shown as the artwork fallback.
  final String title;

  /// Poster or cover URL, when the catalog has one.
  final String? imageUrl;
}

/// Local index of catalog metadata needed by the library.
class LibraryMediaIndex {
  /// Creates an index from the loaded movies and series.
  const new(this._movies, this._series);

  final Map<int, Movie> _movies;
  final Map<int, Series> _series;

  /// Returns a loaded movie by id.
  Movie? movieOf(int id) => _movies[id];

  /// Returns a loaded series by id.
  Series? seriesOf(int id) => _series[id];

  /// Returns the cover of [item], or null when its metadata is unavailable.
  LibraryCover? coverOf(LibraryItem item) {
    if (item.kind == LibraryKind.movie) {
      final movie = _movies[item.id];
      if (movie == null) return null;
      return LibraryCover(movie.title, movie.posterUrl);
    }
    final show = _series[item.id];
    if (show == null) return null;
    return LibraryCover(show.title, show.coverUrl);
  }
}
