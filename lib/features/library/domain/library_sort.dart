/// Order of the titles inside a library folder.
enum LibrarySort {
  /// Most recently saved first.
  recent('recent', 'Añadido recientemente'),

  /// Title, A to Z.
  title('title', 'Título A–Z'),

  /// Release year, oldest first. Useful for sagas.
  yearAsc('yearAsc', 'Año ↑ (más viejo primero)'),

  /// Release year, newest first.
  yearDesc('yearDesc', 'Año ↓ (más nuevo primero)');

  new(this.key, this.label);

  /// Stable key stored in the library blob. Never rename.
  final String key;

  /// Name shown in the UI.
  final String label;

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
