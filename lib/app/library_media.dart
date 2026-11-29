import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:streamora/features/catalog/domain/media.dart';
import 'package:streamora/features/catalog/presentation/catalog_providers.dart';
import 'package:streamora/features/library/presentation/library_media.dart';

/// Resolves library covers from the catalog already loaded by the app.
///
/// Lives in the app layer so the library feature only depends on catalog
/// domain types.
final libraryMediaIndexProvider = Provider<LibraryMediaIndex>((ref) {
  final movies = ref.watch(moviesProvider).value ?? const <Movie>[];
  final series = ref.watch(seriesListProvider).value ?? const <Series>[];
  return LibraryMediaIndex(
    <int, Movie>{for (final movie in movies) movie.id: movie},
    <int, Series>{for (final show in series) show.id: show},
  );
});
