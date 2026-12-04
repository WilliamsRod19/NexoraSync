import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/playlist_repository.dart';
import '../../domain/playlist.dart';
import 'playlist_import_providers.dart';

final playlistsProvider =
    StreamNotifierProvider<PlaylistsNotifier, List<Playlist>>(
      PlaylistsNotifier.new,
    );

class PlaylistsNotifier extends StreamNotifier<List<Playlist>> {
  @override
  Stream<List<Playlist>> build() {
    return ref.watch(playlistRepositoryProvider).watchAll();
  }

  Future<void> add(Playlist playlist) {
    return ref.read(playlistRepositoryProvider).add(playlist);
  }

  Future<void> remove(String id) {
    return ref.read(playlistRepositoryProvider).remove(id);
  }

  Future<void> markSynced(String id) {
    return ref.read(playlistRepositoryProvider).markSynced(id);
  }

  Future<Playlist> refresh(Playlist playlist) {
    return ref.read(playlistImportServiceProvider).refresh(playlist);
  }
}
