/// Order of the titles inside a library folder.
enum LibrarySort {
  /// Most recently saved first.
  recent('recent', 'Añadido recientemente', 'Recientes'),

  /// Title, A to Z.
  title('title', 'Título, de la A a la Z', 'De la A a la Z'),

  /// Release year, oldest first. Useful for sagas.
  yearAsc('yearAsc', 'Año: antiguos primero', 'Año, antiguos primero'),

  /// Release year, newest first.
  yearDesc('yearDesc', 'Año: nuevos primero', 'Año, nuevos primero');

  new(this.key, this.label, this.shortLabel);

  /// Stable key stored in the library blob. Never rename.
  final String key;

  /// Name shown in the UI.
  final String label;

  /// Short name for subtitles and chips.
  final String shortLabel;

  /// Whether this order is by release year.
  bool get isByYear => this == yearAsc || this == yearDesc;

  /// Parses a stored [value], falling back to [recent] when unknown.
  static LibrarySort fromKey(Object? value) {
    for (final sort in values) {
      if (sort.key == value) return sort;
    }
    return recent;
  }
}
