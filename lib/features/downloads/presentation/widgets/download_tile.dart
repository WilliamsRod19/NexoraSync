import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/download_task.dart';
import '../providers/downloads_provider.dart';

class DownloadTile extends ConsumerWidget {
  const DownloadTile({super.key, required this.task});

  final DownloadTask task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final notifier = ref.read(downloadsProvider.notifier);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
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
                        task.track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        task.track.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                _Actions(task: task, notifier: notifier),
              ],
            ),
            if (task.status.isActive) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: task.progress,
                  minHeight: 5,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _statusLine(task),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ] else if (task.status == DownloadStatus.failed) ...[
              const SizedBox(height: 8),
              Text(
                task.error ?? 'Error desconocido',
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _statusLine(DownloadTask task) {
    return switch (task.status) {
      DownloadStatus.queued => 'En cola',
      DownloadStatus.downloading => '${(task.progress * 100).round()}%',
      DownloadStatus.paused => 'Pausada al ${(task.progress * 100).round()}%',
      _ => task.status.label,
    };
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.task, required this.notifier});

  final DownloadTask task;
  final DownloadsNotifier notifier;

  @override
  Widget build(BuildContext context) {
    return switch (task.status) {
      DownloadStatus.downloading => IconButton(
        icon: const Icon(Icons.pause_circle_outline),
        tooltip: 'Pausar',
        onPressed: () => notifier.togglePause(task.id),
      ),
      DownloadStatus.paused => IconButton(
        icon: const Icon(Icons.play_circle_outline),
        tooltip: 'Reanudar',
        onPressed: () => notifier.togglePause(task.id),
      ),
      DownloadStatus.queued => IconButton(
        icon: const Icon(Icons.close),
        tooltip: 'Cancelar',
        onPressed: () => notifier.cancel(task.id),
      ),
      DownloadStatus.failed => IconButton(
        icon: const Icon(Icons.refresh),
        tooltip: 'Reintentar',
        onPressed: () => notifier.retry(task.id),
      ),
      DownloadStatus.completed => const Icon(
        Icons.check_circle_outline,
        color: Color(0xFF0F766E),
      ),
    };
  }
}
