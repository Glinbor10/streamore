import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/app/download_button.dart';
import 'package:streamora/app/downloads.dart';
import 'package:streamora/features/catalog/presentation/playback_targets.dart';
import 'package:streamora/features/downloads/domain/byte_format.dart';
import 'package:streamora/features/downloads/domain/download_item.dart';
import 'package:streamora/features/player/domain/playback.dart';
import 'package:streamora/shared/theme/app_theme.dart';
import 'package:streamora/shared/widgets/layout.dart';

/// The "Descargas" tab: what is saved on the device and what is on its way.
class DownloadsScreen extends ConsumerWidget {
  /// Creates the screen.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final manager = ref.watch(downloadManagerProvider);
    final items = ref.watch(downloadsProvider).value ?? manager.items;

    if (items.isEmpty) {
      return const EmptyView(
        icon: Icons.download_outlined,
        message: 'Aún no has descargado nada.',
      );
    }

    return SafeArea(
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        itemCount: items.length,
        itemBuilder: (context, i) => _DownloadTile(item: items[i]),
      ),
    );
  }
}

class _DownloadTile extends ConsumerWidget {
  const new({required this.item});

  final DownloadItem item;

  String get _status {
    final size = item.totalBytes;
    return switch (item.status) {
      DownloadStatus.queued => 'En cola',
      DownloadStatus.downloading =>
        item.fraction == null
            ? 'Descargando · ${formatBytes(item.receivedBytes)}'
            : 'Descargando ${(item.fraction! * 100).floor()}% · '
                  '${formatBytes(item.receivedBytes)} de '
                  '${formatBytes(size!)}',
      DownloadStatus.completed =>
        size == null ? 'Descargado' : 'Descargado · ${formatBytes(size)}',
      DownloadStatus.failed => 'Falló la descarga',
    };
  }

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    if (item.status != DownloadStatus.completed) return;
    final path = await ref.read(downloadManagerProvider).localPath(item.key);
    if (!context.mounted) return;
    if (path == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se encuentra el archivo.')),
      );
      return;
    }
    play(
      context,
      PlaybackTarget(
        kind: item.kind,
        id: item.id,
        title: item.title,
        subtitle: item.subtitle,
        seriesId: item.seriesId,
        url: path,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final manager = ref.read(downloadManagerProvider);
    final key = item.key;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => unawaited(_open(context, ref)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (item.subtitle != null)
                          Text(
                            item.subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        const SizedBox(height: 2),
                        Text(
                          _status,
                          style: TextStyle(
                            color: item.status == DownloadStatus.failed
                                ? AppColors.live
                                : AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (item.status == DownloadStatus.failed)
                    IconButton(
                      key: Key('download-retry-$key'),
                      tooltip: 'Reintentar',
                      icon: const Icon(Icons.refresh),
                      onPressed: () => unawaited(manager.retry(key)),
                    ),
                  if (item.status == DownloadStatus.queued ||
                      item.status == DownloadStatus.downloading)
                    IconButton(
                      key: Key('download-cancel-$key'),
                      tooltip: 'Cancelar',
                      icon: const Icon(Icons.close),
                      onPressed: () => unawaited(manager.remove(key)),
                    )
                  else
                    IconButton(
                      key: Key('download-delete-$key'),
                      tooltip: 'Eliminar',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        if (item.status != DownloadStatus.completed ||
                            await confirmDeleteDownload(context)) {
                          await manager.remove(key);
                        }
                      },
                    ),
                ],
              ),
              if (item.status == DownloadStatus.downloading) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: LinearProgressIndicator(
                    value: item.fraction,
                    color: AppColors.accent,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
