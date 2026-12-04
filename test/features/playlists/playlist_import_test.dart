import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexorasync/core/domain/track.dart';
import 'package:nexorasync/data/database/app_database.dart';
import 'package:nexorasync/features/playlists/data/playlist_import_service.dart';
import 'package:nexorasync/features/playlists/data/playlist_repository.dart';
import 'package:nexorasync/features/playlists/data/youtube/youtube_api.dart';
import 'package:nexorasync/features/playlists/domain/playlist_import_exception.dart';

class _FakeSource implements YouTubePlaylistSource {
  _FakeSource(this.result);

  ImportedPlaylist result;
  String? lastPlaylistId;

  @override
  Future<ImportedPlaylist> fetch(String playlistId) async {
    lastPlaylistId = playlistId;
    return result;
  }
}

const _trackA = Track(
  id: 'yt-a',
  title: 'Midnight Drive',
  artist: 'The Night Owls',
  album: 'Road Trip',
  duration: Duration(minutes: 3, seconds: 42),
);

const _trackB = Track(
  id: 'yt-b',
  title: 'Neon Sky',
  artist: 'Lumen',
  album: 'Road Trip',
  duration: Duration(minutes: 3, seconds: 18),
);

void main() {
  late AppDatabase database;
  late PlaylistRepository repository;
  late _FakeSource source;
  late PlaylistImportService service;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = PlaylistRepository(database);
    source = _FakeSource(
      const ImportedPlaylist(title: 'Road Trip', tracks: [_trackA, _trackB]),
    );
    service = PlaylistImportService(source, repository);
  });

  tearDown(() async {
    await database.close();
  });

  test('importa una playlist de YouTube y guarda sus canciones', () async {
    final playlist = await service.importFromUrl(
      'https://www.youtube.com/playlist?list=PL123',
    );

    expect(source.lastPlaylistId, 'PL123');
    expect(playlist.name, 'Road Trip');
    expect(playlist.trackCount, 2);
    expect(playlist.lastSyncedAt, isNotNull);

    final stored = await repository.fetchAll();
    expect(stored, hasLength(1));
    expect(stored.single.tracks.map((track) => track.id), ['yt-a', 'yt-b']);
  });

  test('actualiza nombre y canciones conservando el ID', () async {
    final playlist = await service.importFromUrl(
      'https://www.youtube.com/playlist?list=PL123',
    );
    source.result = const ImportedPlaylist(
      title: 'Road Trip 2026',
      tracks: [_trackA],
    );

    final updated = await service.refresh(playlist);

    expect(updated.id, playlist.id);
    expect(updated.name, 'Road Trip 2026');
    expect(updated.trackCount, 1);

    final stored = await repository.fetchAll();
    expect(stored.single.name, 'Road Trip 2026');
    expect(stored.single.tracks.map((track) => track.id), ['yt-a']);
  });

  test('rechaza URLs inválidas', () async {
    await expectLater(
      service.importFromUrl('no-es-url'),
      throwsA(isA<PlaylistImportException>()),
    );
  });

  test('rechaza Spotify por ahora', () async {
    await expectLater(
      service.importFromUrl('https://open.spotify.com/playlist/abc'),
      throwsA(
        isA<PlaylistImportException>().having(
          (error) => error.message,
          'message',
          contains('Spotify'),
        ),
      ),
    );
  });

  test('rechaza enlaces de YouTube sin parámetro list', () async {
    await expectLater(
      service.importFromUrl('https://www.youtube.com/watch?v=abc'),
      throwsA(isA<PlaylistImportException>()),
    );
  });
}
