import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/app/downloads.dart';
import 'package:streamora/features/downloads/domain/download_item.dart';
import 'package:streamora/features/player/domain/playback.dart';
import 'package:streamora/shared/theme/app_theme.dart';

/// Button that downloads a movie or episode for offline viewing.
///
/// Its look follows the download: offer, waiting, progress, done, failed.
/// Tapping while it runs cancels it, and tapping a finished one asks before
/// deleting the file. Renders nothing for live TV.
class DownloadButton extends ConsumerWidget {
  /// Creates the button for [target].
  ///
  /// With [compact] it is an icon with a tooltip, for crowded bars.
  const new({required this.target, this.compact = false, super.key});

  /// What to download.
  final PlaybackTarget target;

  /// Whether to show only an icon.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fresh = downloadItemOf(target);
    if (fresh == null) return const SizedBox.shrink();
    final manager = ref.watch(downloadManagerProvider);
    final items = ref.watch(downloadsProvider).value ?? manager.items;
    DownloadItem? current;
    for (final item in items) {
      if (item.key == fresh.key) current = item;
    }
    final status = current?.status;

    final (icon, label) = switch (status) {
      null => (const Icon(Icons.download_outlined), 'Descargar'),
      DownloadStatus.queued => (const Icon(Icons.hourglass_empty), 'En cola'),
      DownloadStatus.downloading => (
        _Progress(value: current!.fraction),
        _percent(current),
      ),
      DownloadStatus.completed => (
        const Icon(Icons.download_done, color: AppColors.accent),
        'Descargado',
      ),
      DownloadStatus.failed => (
        const Icon(Icons.error_outline, color: AppColors.live),
        'Reintentar',
      ),
    };

    Future<void> onPressed() async {
      switch (status) {
        case null:
          await manager.enqueue(fresh);
        case DownloadStatus.failed:
          await manager.retry(fresh.key);
        case DownloadStatus.queued || DownloadStatus.downloading:
          await manager.remove(fresh.key);
        case DownloadStatus.completed:
          if (await _confirmDelete(context) && context.mounted) {
            await manager.remove(fresh.key);
          }
      }
    }

    if (compact) {
      return IconButton(
        key: const Key('download-button'),
        tooltip: label,
        icon: icon,
        color: Colors.white,
        onPressed: () => unawaited(onPressed()),
      );
    }
    return OutlinedButton.icon(
      key: const Key('download-button'),
      onPressed: () => unawaited(onPressed()),
      icon: icon,
      label: Text(label),
    );
  }

  String _percent(DownloadItem item) {
    final fraction = item.fraction;
    return fraction == null
        ? 'Descargando'
        : 'Descargando ${(fraction * 100).floor()}%';
  }
}

class _Progress extends StatelessWidget {
  const new({required this.value});

  final double? value;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 20,
    child: CircularProgressIndicator(
      value: value,
      strokeWidth: 2.5,
      color: AppColors.accent,
    ),
  );
}

/// Asks whether to delete a finished download.
Future<bool> _confirmDelete(BuildContext context) async {
  final delete = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('¿Eliminar la descarga?'),
      content: const Text('Se borrará el archivo del dispositivo.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Conservar'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Eliminar'),
        ),
      ],
    ),
  );
  return delete ?? false;
}
