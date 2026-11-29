import 'package:material_ui/material_ui.dart';

/// A stable, local icon choice for a user-created folder.
@immutable
class LibraryIconOption {
  /// Creates an option with its stored key and label.
  const new(this.key, this.label, this.icon);

  /// Value persisted in `LibraryFolder.icon`.
  final String key;

  /// Human readable label for the picker.
  final String label;

  /// Material icon shown on the card.
  final IconData icon;
}

/// Icons offered when creating or renaming a folder.
const libraryIcons = <LibraryIconOption>[
  LibraryIconOption('star', 'Estrella', Icons.star_rounded),
  LibraryIconOption('heart', 'Favoritos', Icons.favorite_rounded),
  LibraryIconOption('bolt', 'Acción', Icons.bolt_rounded),
  LibraryIconOption('book', 'Lecturas', Icons.menu_book_rounded),
  LibraryIconOption('travel', 'Viajes', Icons.flight_takeoff_rounded),
  LibraryIconOption('music', 'Música', Icons.music_note_rounded),
  LibraryIconOption('game', 'Juegos', Icons.sports_esports_rounded),
  LibraryIconOption('folder', 'Carpeta', Icons.folder_rounded),
];

/// Resolves a stored key, falling back to a neutral folder icon.
IconData libraryIconData(String? key) {
  for (final option in libraryIcons) {
    if (option.key == key) return option.icon;
  }
  return Icons.folder_outlined;
}

/// Resolves the label of a stored key for tooltips.
String libraryIconLabel(String? key) {
  for (final option in libraryIcons) {
    if (option.key == key) return option.label;
  }
  return 'Carpeta';
}
