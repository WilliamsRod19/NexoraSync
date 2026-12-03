import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/track_tile.dart';
import '../../downloads/presentation/providers/downloads_provider.dart';
import '../../playlists/domain/playlist.dart';
import '../../playlists/presentation/providers/playlists_provider.dart';
import 'providers/sync_providers.dart';

class SyncScreen extends ConsumerWidget {
  const SyncScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlists = ref.watch(playlistsProvider);

    return playlists.when(
      data: (items) => _SyncBody(playlists: items),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => EmptyState(
        icon: Icons.error_outline,
        title: 'No se pudieron cargar las playlists',
        message: '$error',
      ),
    );
  }
}

class _SyncBody extends ConsumerWidget {
  const _SyncBody({required this.playlists});

  final List<Playlist> playlists;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final selected = ref.watch(syncSelectionProvider);
    final result = ref.watch(syncResultProvider);

    if (playlists.isEmpty) {
      return const EmptyState(
        icon: Icons.queue_music_outlined,
        title: 'Sin playlists para verificar',
        message: 'Vinculá una playlist desde la pestaña Playlists.',
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const SectionHeader(title: 'Playlists a verificar'),
        for (final playlist in playlists)
          CheckboxListTile(
            value: selected.contains(playlist.id),
            onChanged: (_) {
              ref.read(syncSelectionProvider.notifier).toggle(playlist.id);
            },
            title: Text(playlist.name),
            subtitle: Text('${playlist.trackCount} canciones'),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: selected.isEmpty
              ? null
              : () => ref.read(syncResultProvider.notifier).verify(),
          icon: const Icon(Icons.sync),
          label: const Text('Verificar seleccionadas'),
        ),
        if (result != null) ...[
          const SizedBox(height: 28),
          const SectionHeader(title: 'Resultado'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${result.total} canciones analizadas',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _Metric(
                          label: 'Existentes',
                          value: '${result.existing.length}',
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      Expanded(
                        child: _Metric(
                          label: 'Faltantes',
                          value: '${result.missing.length}',
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: result.progress,
                      minHeight: 6,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Verificado ${formatRelativeDate(result.checkedAt)} a las '
                    '${formatTime(result.checkedAt)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (result.missing.isEmpty) ...[
            const SizedBox(height: 16),
            const EmptyState(
              icon: Icons.check_circle_outline,
              title: 'Todo sincronizado',
              message:
                  'No hay canciones faltantes en las playlists seleccionadas.',
            ),
          ] else ...[
            const SizedBox(height: 24),
            SectionHeader(
              title: 'Canciones faltantes',
              trailing: Text(
                '${result.missing.length}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            for (var index = 0; index < result.missing.length; index++)
              TrackTile(
                track: result.missing[index],
                showDivider: index < result.missing.length - 1,
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () async {
                final confirmed = await showConfirmDialog(
                  context,
                  title: 'Iniciar descargas',
                  message:
                      'Se agregarán ${result.missing.length} canciones a la cola de descargas.',
                  confirmLabel: 'Descargar',
                );
                if (!confirmed) return;

                ref.read(downloadsProvider.notifier).enqueue(result.missing);
                ref.read(syncResultProvider.notifier).clear();

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '${result.missing.length} descargas agregadas a la cola',
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.download_outlined),
              label: const Text('Descargar faltantes'),
            ),
          ],
        ],
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
