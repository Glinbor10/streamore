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
  builder: (sheetContext) => SafeArea(
    child: ListView(
      shrinkWrap: true,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(
            title,
            style: Theme.of(
              sheetContext,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        for (final option in options)
          ListTile(
            selected: option.selected,
            selectedColor: AppColors.accent,
            selectedTileColor: AppColors.surfaceHigh,
            textColor: AppColors.text,
            iconColor: AppColors.accent,
            title: Text(option.label),
            trailing: option.selected ? const Icon(Icons.check) : null,
            onTap: () async {
              await option.onSelected();
              if (sheetContext.mounted) Navigator.pop(sheetContext);
            },
          ),
        if (options.isEmpty && emptyMessage != null)
          ListTile(
            title: Text(
              emptyMessage,
              style: const TextStyle(color: AppColors.textMuted),
            ),
          ),
      ],
    ),
  ),
);
