import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../domain/playlist.dart';
import '../domain/playlist_import_exception.dart';
import 'playlist_detail_screen.dart';
import 'providers/playlists_provider.dart';
import 'widgets/playlist_card.dart';

class PlaylistsScreen extends ConsumerWidget {
  const PlaylistsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlists = ref.watch(playlistsProvider);

    return playlists.when(
      data: (items) => _PlaylistsBody(playlists: items),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => EmptyState(
        icon: Icons.error_outline,
        title: 'No se pudieron cargar las playlists',
        message: '$error',
      ),
    );
  }
}

class _PlaylistsBody extends ConsumerStatefulWidget {
  const _PlaylistsBody({required this.playlists});

  final List<Playlist> playlists;

  @override
  ConsumerState<_PlaylistsBody> createState() => _PlaylistsBodyState();
}

class _PlaylistsBodyState extends ConsumerState<_PlaylistsBody> {
  final _refreshing = <String>{};

  Future<void> _refresh(Playlist playlist) async {
    if (_refreshing.contains(playlist.id)) return;

    setState(() => _refreshing.add(playlist.id));
    final messenger = ScaffoldMessenger.of(context);

    try {
      final updated = await ref
          .read(playlistsProvider.notifier)
          .refresh(playlist);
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
      if (mounted) setState(() => _refreshing.remove(playlist.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final playlists = widget.playlists;

    if (playlists.isEmpty) {
      return const EmptyState(
        icon: Icons.queue_music_outlined,
        title: 'Sin playlists vinculadas',
        message: 'Agregá una playlist de YouTube con el botón de abajo.',
      );
    }

    final totalTracks = playlists.fold<int>(
      0,
      (sum, playlist) => sum + playlist.trackCount,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Text(
          '$totalTracks canciones en ${playlists.length} playlists',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        for (final playlist in playlists) ...[
          PlaylistCard(
            playlist: playlist,
            isRefreshing: _refreshing.contains(playlist.id),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PlaylistDetailScreen(playlistId: playlist.id),
                ),
              );
            },
            onRefresh: () => _refresh(playlist),
            onDelete: () async {
              final confirmed = await showConfirmDialog(
                context,
                title: 'Eliminar playlist',
                message: '¿Querés desvincular "${playlist.name}"?',
                confirmLabel: 'Eliminar',
              );
              if (confirmed) {
                await ref.read(playlistsProvider.notifier).remove(playlist.id);
              }
            },
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}
