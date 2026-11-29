import 'package:meta/meta.dart';

/// Type of a saved catalog item.
enum LibraryKind {
  /// A saved movie.
  movie,

  /// A saved series.
  series,
}

/// A saved movie or series, identified without any provider metadata.
@immutable
class LibraryItem {
  /// Creates a saved item.
  const new({
    required this.key,
    required this.kind,
    required this.id,
    required this.folderId,
    required this.addedAtMs,
  });

  /// Local key, e.g. `movie:12` or `series:34`.
  final String key;

  /// Whether this is a movie or a series.
  final LibraryKind kind;

  /// Identifier inside the current catalog.
  final int id;

  /// Folder holding this item.
  final String folderId;

  /// When the item was saved, in milliseconds since the epoch.
  final int addedAtMs;

  /// Builds the local key for an item of [kind] with [id].
  static String keyFor(LibraryKind kind, int id) => '${kind.name}:$id';

  /// Serializes this item to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'key': key,
    'kind': kind.name,
    'id': id,
    'folderId': folderId,
    'addedAtMs': addedAtMs,
  };

  /// Parses an item, returning null for malformed or unknown data.
  static LibraryItem? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final kindName = value['kind'];
    if (kindName is! String) return null;
    LibraryKind kind;
    try {
      kind = LibraryKind.values.byName(kindName);
    } on Object {
      return null;
    }
    final id = value['id'];
    final folderId = value['folderId'];
    final addedAtMs = value['addedAtMs'];
    final key = value['key'];
    if (id is! int || folderId is! String || addedAtMs is! int) return null;
    return LibraryItem(
      key: key is String ? key : keyFor(kind, id),
      kind: kind,
      id: id,
      folderId: folderId,
      addedAtMs: addedAtMs,
    );
  }
}

/// A folder of the local library.
@immutable
class LibraryFolder {
  /// Creates a folder with an optional stable palette icon key.
  const new({required this.id, required this.name, this.icon});

  /// Built-in folder for [kind].
  // ignore: prefer_constructors_over_static_methods
  static LibraryFolder defaultFor(LibraryKind kind) => switch (kind) {
    LibraryKind.movie => const LibraryFolder(id: movies, name: 'Películas'),
    LibraryKind.series => const LibraryFolder(id: series, name: 'Series'),
  };

  /// Built-in folder for saved movies.
  static const movies = 'movies';

  /// Built-in folder for saved series.
  static const series = 'series';

  /// Stable identifier.
  final String id;

  /// Name shown in the UI.
  final String name;

  /// Optional stable key from the UI icon palette.
  final String? icon;

  /// Whether this is one of the two built-in folders.
  bool get isDefault => id == movies || id == series;

  /// Copy with a different name or icon.
  LibraryFolder copyWith({String? name, String? icon}) => LibraryFolder(
    id: id,
    name: name ?? this.name,
    icon: icon ?? this.icon,
  );

  /// Default folder id for [kind].
  static String defaultId(LibraryKind kind) => defaultFor(kind).id;

  /// Serializes this folder to JSON. Old blobs without [icon] stay valid.
  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    if (icon != null) 'icon': icon,
  };

  /// Parses a folder, returning null for malformed or built-in data.
  static LibraryFolder? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final id = value['id'];
    final name = value['name'];
    final icon = value['icon'];
    if (id is! String || name is! String) return null;
    if (id.isEmpty || name.isEmpty || id == movies || id == series) {
      return null;
    }
    return LibraryFolder(
      id: id,
      name: name,
      icon: icon is String && icon.isNotEmpty ? icon : null,
    );
  }
}

/// Snapshot of folders and saved items, used by the library UI.
@immutable
class LibraryState {
  /// Creates a snapshot.
  const new({required this.folders, required this.items});

  /// Folders in display order (built-ins first).
  final List<LibraryFolder> folders;

  /// Saved items.
  final List<LibraryItem> items;

  /// Whether [key] is saved.
  bool contains(String key) => items.any((item) => item.key == key);

  /// Items of [folderId], newest first.
  List<LibraryItem> inFolder(String folderId) =>
      items.where((item) => item.folderId == folderId).toList()
        ..sort((a, b) => b.addedAtMs.compareTo(a.addedAtMs));

  /// Whether [folderId] still exists in this snapshot.
  bool hasFolder(String folderId) =>
      folders.any((folder) => folder.id == folderId);
}
