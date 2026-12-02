import 'package:material_ui/material_ui.dart';
import 'package:streamora/shared/theme/app_theme.dart';

/// Human readable name of an audio or subtitle track.
String trackLabel({
  required String? title,
  required String? language,
  required String id,
  required String fallback,
}) {
  final parts = <String>[
    if (title != null && title.trim().isNotEmpty) title.trim(),
    if (language != null && language.trim().isNotEmpty) language.trim(),
    if (id.trim().isNotEmpty) '#$id',
  ];
  return parts.isEmpty ? fallback : parts.join(' · ');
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
