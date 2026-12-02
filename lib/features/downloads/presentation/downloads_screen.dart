import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../domain/download_task.dart';
import 'providers/downloads_provider.dart';
import 'widgets/download_tile.dart';

class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tasks = ref.watch(downloadsProvider);

    if (tasks.isEmpty) {
      return const EmptyState(
        icon: Icons.download_outlined,
        title: 'Sin descargas',
        message: 'Las canciones que envíes desde Sincronizar aparecerán acá.',
      );
    }

    final active = tasks.where((task) => task.status.isActive).toList();
    final completed = tasks
        .where((task) => task.status == DownloadStatus.completed)
        .toList();
    final failed = tasks
        .where((task) => task.status == DownloadStatus.failed)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(
          '${active.length} activas · ${completed.length} completadas',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 20),
        if (active.isNotEmpty) ...[
          const SectionHeader(title: 'En curso'),
          for (var index = 0; index < active.length; index++) ...[
            DownloadTile(task: active[index]),
            if (index < active.length - 1) const SizedBox(height: 12),
          ],
          const SizedBox(height: 24),
        ],
        if (completed.isNotEmpty) ...[
          const SectionHeader(title: 'Completadas'),
          for (var index = 0; index < completed.length; index++) ...[
            DownloadTile(task: completed[index]),
            if (index < completed.length - 1) const SizedBox(height: 12),
          ],
          const SizedBox(height: 24),
        ],
        if (failed.isNotEmpty) ...[
          const SectionHeader(title: 'Fallidas'),
          for (var index = 0; index < failed.length; index++) ...[
            DownloadTile(task: failed[index]),
            if (index < failed.length - 1) const SizedBox(height: 12),
          ],
        ],
      ],
    );
  }
}
