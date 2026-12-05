import 'package:streamora/features/catalog/domain/catalog_query.dart';
import 'package:streamora/features/library/domain/library_item.dart';
import 'package:streamora/features/library/domain/library_sort.dart';
import 'package:streamora/shared/text_normalizer.dart';

/// Catalog data needed to order a library item.
typedef LibraryMeta = ({String title, String? year});

/// Returns a copy of [items] ordered by [sort].
///
/// The library stores only identifiers, so [metaOf] supplies the title and
/// year from the catalog. Items without metadata go last, and so do items
/// without a usable year in the year orders. Ties fall back to the title.
/// Does not modify [items].
List<LibraryItem> sortLibraryItems(
  List<LibraryItem> items,
  LibrarySort sort,
  LibraryMeta? Function(LibraryItem item) metaOf,
) {
  int byTitle(LibraryMeta a, LibraryMeta b) {
    final c = TextNormalizer.normalize(a.title)
        .compareTo(TextNormalizer.normalize(b.title));
    return c != 0 ? c : a.title.compareTo(b.title);
  }

  int compare(LibraryItem a, LibraryItem b) {
    final aMeta = metaOf(a);
    final bMeta = metaOf(b);
    if (aMeta == null || bMeta == null) {
      if (aMeta == null && bMeta == null) return b.addedAtMs - a.addedAtMs;
      return aMeta == null ? 1 : -1;
    }
    switch (sort) {
      case LibrarySort.recent:
        return b.addedAtMs.compareTo(a.addedAtMs);
      case LibrarySort.title:
        return byTitle(aMeta, bMeta);
      case LibrarySort.yearAsc:
      case LibrarySort.yearDesc:
        final aYear = releaseYear(aMeta.year);
        final bYear = releaseYear(bMeta.year);
        if (aYear == null || bYear == null) {
          if (aYear == null && bYear == null) return byTitle(aMeta, bMeta);
          return aYear == null ? 1 : -1;
        }
        final c = sort == LibrarySort.yearAsc
            ? aYear.compareTo(bYear)
            : bYear.compareTo(aYear);
        return c != 0 ? c : byTitle(aMeta, bMeta);
    }
  }

  return [...items]..sort(compare);
}
