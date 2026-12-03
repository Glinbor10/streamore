import 'package:material_ui/material_ui.dart';
import 'package:streamora/shared/theme/app_theme.dart';

/// One row of an action sheet.
class SheetAction {
  /// Creates an action.
  const new({
    required this.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.destructive = false,
  });

  /// Key of the row, for tests.
  final Key key;

  /// Icon at the start of the row.
  final IconData icon;

  /// Row text.
  final String label;

  /// Runs after the sheet closes.
  final VoidCallback onTap;

  /// Whether the action is available; unavailable ones are dimmed.
  final bool enabled;

  /// Draws the row in red, for actions that cannot be undone.
  final bool destructive;
}

/// Shows a themed bottom sheet with [actions], like the track picker.
Future<void> showActionSheet(
  BuildContext context, {
  required String title,
  required List<SheetAction> actions,
}) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: AppColors.surface,
  showDragHandle: true,
  isScrollControlled: true,
  constraints: const BoxConstraints(maxWidth: 640),
  builder: (sheetContext) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(sheetContext).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const Divider(height: 1, color: AppColors.surfaceHigh),
        for (final action in actions)
          ListTile(
            key: action.key,
            enabled: action.enabled,
            leading: Icon(action.icon),
            iconColor: action.destructive ? AppColors.live : AppColors.text,
            textColor: action.destructive ? AppColors.live : AppColors.text,
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            title: Text(action.label),
            onTap: () {
              Navigator.pop(sheetContext);
              action.onTap();
            },
          ),
        const SizedBox(height: 8),
      ],
    ),
  ),
);
