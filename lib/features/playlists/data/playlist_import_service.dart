import '../domain/playlist.dart';
import '../domain/playlist_import_exception.dart';
import 'playlist_repository.dart';
import 'youtube/youtube_api.dart';

class PlaylistImportService {
  PlaylistImportService(this._source, this._repository);

  final YouTubePlaylistSource _source;
  final PlaylistRepository _repository;

  Future<Playlist> importFromUrl(String rawUrl) async {
    final url = rawUrl.trim();
    if (!isValidPlaylistUrl(url)) {
      throw const PlaylistImportException(
        'Ingresá una URL válida de YouTube o Spotify.',
      );
    }

    if (detectPlatform(url) == MusicPlatform.spotify) {
      throw const PlaylistImportException(
        'La integración con Spotify todavía no está disponible. '
        'Usá un enlace de YouTube.',
      );
    }

    final playlistId = extractYouTubePlaylistId(url);
    if (playlistId == null) {
      throw const PlaylistImportException(
        'El enlace no corresponde a una playlist de YouTube '
        '(falta el parámetro list).',
      );
    }

    final imported = await _source.fetch(playlistId);
    final now = DateTime.now();
    final playlist = Playlist(
      id: 'p-${now.microsecondsSinceEpoch}',
      name: imported.title,
      url: url,
      platform: MusicPlatform.youtube,
      tracks: imported.tracks,
      lastSyncedAt: now,
    );

    await _repository.add(playlist);
    return playlist;
  }

  Future<Playlist> refresh(Playlist playlist) async {
    final playlistId = extractYouTubePlaylistId(playlist.url);
    if (playlistId == null) {
      throw const PlaylistImportException(
        'La URL guardada no es válida. Eliminá la playlist y volvé a '
        'vincularla.',
      );
    }

    final imported = await _source.fetch(playlistId);
    final updated = playlist.copyWith(
      name: imported.title,
      tracks: imported.tracks,
      lastSyncedAt: DateTime.now(),
    );

    await _repository.add(updated);
    return updated;
  }
}
