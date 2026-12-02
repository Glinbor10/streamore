import 'package:material_ui/material_ui.dart';
import 'package:streamora/shared/theme/app_theme.dart';

/// Spanish names of the languages tracks usually come in, keyed by their
/// ISO 639-1 and 639-2 codes.
const Map<String, String> _languageNames = {
  'es': 'Español',
  'spa': 'Español',
  'en': 'Inglés',
  'eng': 'Inglés',
  'fr': 'Francés',
  'fra': 'Francés',
  'fre': 'Francés',
  'de': 'Alemán',
  'deu': 'Alemán',
  'ger': 'Alemán',
  'it': 'Italiano',
  'ita': 'Italiano',
  'pt': 'Portugués',
  'por': 'Portugués',
  'ca': 'Catalán',
  'cat': 'Catalán',
  'eu': 'Euskera',
  'eus': 'Euskera',
  'baq': 'Euskera',
  'gl': 'Gallego',
  'glg': 'Gallego',
  'ja': 'Japonés',
  'jpn': 'Japonés',
  'ko': 'Coreano',
  'kor': 'Coreano',
  'zh': 'Chino',
  'zho': 'Chino',
  'chi': 'Chino',
  'ru': 'Ruso',
  'rus': 'Ruso',
  'ar': 'Árabe',
  'ara': 'Árabe',
  'nl': 'Neerlandés',
  'nld': 'Neerlandés',
  'dut': 'Neerlandés',
  'pl': 'Polaco',
  'pol': 'Polaco',
  'tr': 'Turco',
  'tur': 'Turco',
  'hi': 'Hindi',
  'hin': 'Hindi',
};

/// Language name for a track language code, or null when there is none.
String? _languageName(String? code) {
  final value = code?.trim().toLowerCase();
  if (value == null || value.isEmpty || value == 'und') return null;
  return _languageNames[value] ?? value.toUpperCase();
}

String _baseLabel(({String? title, String? language}) track, String fallback) {
  final title = track.title?.trim() ?? '';
  final language = _languageName(track.language);
  if (title.isEmpty) return language ?? fallback;
  if (language == null ||
      title.toLowerCase().contains(language.toLowerCase())) {
    return title;
  }
  return '$title · $language';
}

/// Readable names for a list of audio or subtitle tracks.
///
/// Shows the language in Spanish next to a descriptive title ("Forzados ·
/// Español") and numbers tracks that would otherwise look the same.
List<String> trackLabels(
  List<({String? title, String? language})> tracks, {
  required String fallback,
}) {
  final base = [for (final track in tracks) _baseLabel(track, fallback)];
  final totals = <String, int>{};
  for (final label in base) {
    totals[label] = (totals[label] ?? 0) + 1;
  }
  final seen = <String, int>{};
  return [
    for (final label in base)
      if (totals[label]! > 1)
        '$label (${seen.update(label, (n) => n + 1, ifAbsent: () => 1)})'
      else
        label,
  ];
}

/// Id of the track that is really playing.
///
/// When the player is on automatic selection ([current] is `auto`), the
/// track mpv picked ([resolved]) is the active one; [resolved] is null when
/// it could not be read.
String? activeTrackId({required String current, required String? resolved}) =>
    current == 'auto' ? resolved : current;

/// One row of the track picker.
@immutable
class TrackPickerOption {
  /// Creates an option.
  const new({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  /// Text shown in the row.
  final String label;

  /// Whether this is the track in use.
  final bool selected;

  /// Applies the choice; the sheet closes once it completes.
  final Future<void> Function() onSelected;
}

/// Opens the themed picker used for audio and subtitle tracks.
///
/// [emptyMessage] is shown only when there are no [options].
Future<void> showTrackPicker(
  BuildContext context, {
  required String title,
  required List<TrackPickerOption> options,
  String? emptyMessage,
}) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: AppColors.surface,
  showDragHandle: true,
  isScrollControlled: true,
  constraints: BoxConstraints(
    maxWidth: 640,
    maxHeight: MediaQuery.sizeOf(context).height * 0.7,
  ),
  builder: (sheetContext) {
    final textTheme = Theme.of(sheetContext).textTheme;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text(
              title,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const Divider(height: 1, color: AppColors.surfaceHigh),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                for (final option in options)
                  ListTile(
                    dense: true,
                    selected: option.selected,
                    selectedColor: AppColors.accent,
                    selectedTileColor: AppColors.surfaceHigh,
                    textColor: AppColors.textMuted,
                    iconColor: AppColors.accent,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                    title: Text(
                      option.label,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: option.selected ? FontWeight.w600 : null,
                      ),
                    ),
                    trailing: option.selected ? const Icon(Icons.check) : null,
                    onTap: () async {
                      await option.onSelected();
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                    },
                  ),
                if (options.isEmpty && emptyMessage != null)
                  ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                    title: Text(
                      emptyMessage,
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  },
);
