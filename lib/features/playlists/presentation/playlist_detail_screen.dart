import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/track_tile.dart';
import '../domain/playlist.dart';
import '../domain/playlist_import_exception.dart';
import 'providers/playlists_provider.dart';

class PlaylistDetailScreen extends ConsumerWidget {
  const PlaylistDetailScreen({super.key, required this.playlistId});

  final String playlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlists = ref.watch(playlistsProvider);

    return playlists.when(
      data: (items) {
        final index = items.indexWhere((item) => item.id == playlistId);
        if (index == -1) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyState(
              icon: Icons.error_outline,
              title: 'Playlist no encontrada',
            ),
          );
        }
        return _PlaylistDetailBody(playlist: items[index]);
      },
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.error_outline,
          title: 'No se pudo cargar la playlist',
          message: '$error',
        ),
      ),
    );
  }
}

class _PlaylistDetailBody extends ConsumerStatefulWidget {
  const _PlaylistDetailBody({required this.playlist});

  final Playlist playlist;

  @override
  ConsumerState<_PlaylistDetailBody> createState() =>
      _PlaylistDetailBodyState();
}

class _PlaylistDetailBodyState extends ConsumerState<_PlaylistDetailBody> {
  bool _refreshing = false;

  Future<void> _refresh() async {
    if (_refreshing) return;

    setState(() => _refreshing = true);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final updated = await ref
          .read(playlistsProvider.notifier)
          .refresh(widget.playlist);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${updated.name}: ${updated.trackCount} canciones actualizadas',
          ),
        ),
      );
    } on PlaylistImportException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No se pudo actualizar la playlist.')),
      );
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final playlist = widget.playlist;

    return Scaffold(
      appBar: AppBar(
        title: Text(playlist.name),
        actions: [
          if (_refreshing)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Actualizar',
              onPressed: _refresh,
            ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Eliminar',
            onPressed: () async {
              final confirmed = await showConfirmDialog(
                context,
                title: 'Eliminar playlist',
                message: '¿Querés desvincular "${playlist.name}"?',
                confirmLabel: 'Eliminar',
              );
              if (!confirmed) return;
              await ref.read(playlistsProvider.notifier).remove(playlist.id);
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _iconFor(playlist.platform),
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          playlist.platform.label,
                          style: theme.textTheme.labelLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${playlist.trackCount} canciones',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    playlist.lastSyncedAt == null
                        ? 'Sin verificar'
                        : 'Actualizada ${formatRelativeDate(playlist.lastSyncedAt!)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          SectionHeader(
            title: 'Canciones',
            trailing: Text(
              '${playlist.trackCount}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          if (playlist.tracks.isEmpty)
            const EmptyState(
              icon: Icons.music_note_outlined,
              title: 'Playlist vacía',
              message: 'Actualizá la playlist para cargar sus canciones.',
            )
          else
            for (var index = 0; index < playlist.tracks.length; index++)
              TrackTile(
                track: playlist.tracks[index],
                leading: Text(
                  '${index + 1}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                showDivider: index < playlist.tracks.length - 1,
              ),
        ],
      ),
    );
  }

  IconData _iconFor(MusicPlatform platform) => switch (platform) {
    MusicPlatform.youtube => Icons.play_circle_outline,
    MusicPlatform.spotify => Icons.graphic_eq,
    MusicPlatform.unknown => Icons.link,
  };
}
