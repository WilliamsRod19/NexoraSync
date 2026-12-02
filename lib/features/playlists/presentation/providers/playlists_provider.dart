import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/mock/mock_data.dart';
import '../../domain/playlist.dart';

final playlistsProvider = NotifierProvider<PlaylistsNotifier, List<Playlist>>(
  PlaylistsNotifier.new,
);

class PlaylistsNotifier extends Notifier<List<Playlist>> {
  @override
  List<Playlist> build() => buildMockPlaylists();

  void add(Playlist playlist) {
    state = [...state, playlist];
  }

  void remove(String id) {
    state = state.where((playlist) => playlist.id != id).toList();
  }

  void markSynced(String id) {
    state = [
      for (final playlist in state)
        if (playlist.id == id)
          playlist.copyWith(lastSyncedAt: DateTime.now())
        else
          playlist,
    ];
  }
}
