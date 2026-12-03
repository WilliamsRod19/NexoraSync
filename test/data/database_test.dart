import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexorasync/core/domain/track.dart';
import 'package:nexorasync/data/database/app_database.dart';
import 'package:nexorasync/data/database/seed/demo_seed.dart';
import 'package:nexorasync/data/mock/mock_data.dart';
import 'package:nexorasync/features/history/data/history_repository.dart';
import 'package:nexorasync/features/history/domain/history_entry.dart';
import 'package:nexorasync/features/library/data/library_repository.dart';
import 'package:nexorasync/features/playlists/data/playlist_repository.dart';
import 'package:nexorasync/features/playlists/domain/playlist.dart';

const _trackA = Track(
  id: 't1',
  title: 'Midnight Drive',
  artist: 'The Night Owls',
  album: 'After Hours',
  duration: Duration(minutes: 3, seconds: 42),
);

const _trackB = Track(
  id: 't2',
  title: 'Neon Sky',
  artist: 'Lumen',
  album: 'City Pop',
  duration: Duration(minutes: 3, seconds: 18),
);

Playlist _playlist({
  String id = 'p1',
  List<Track> tracks = const [_trackA, _trackB],
  DateTime? lastSyncedAt,
}) {
  return Playlist(
    id: id,
    name: 'Road Trip',
    url: 'https://www.youtube.com/playlist?list=road-trip',
    platform: MusicPlatform.youtube,
    tracks: tracks,
    lastSyncedAt: lastSyncedAt,
  );
}

void main() {
  late AppDatabase database;
  late PlaylistRepository playlists;
  late LibraryRepository library;
  late HistoryRepository history;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    playlists = PlaylistRepository(database);
    library = LibraryRepository(database);
    history = HistoryRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('guarda playlists con sus canciones en orden', () async {
    final syncedAt = DateTime(2026, 1, 2, 3, 4, 5);
    await playlists.add(_playlist(lastSyncedAt: syncedAt));

    final stored = await playlists.fetchAll();

    expect(stored, hasLength(1));
    expect(stored.single.name, 'Road Trip');
    expect(stored.single.platform, MusicPlatform.youtube);
    expect(stored.single.tracks.map((track) => track.id), ['t1', 't2']);
    expect(stored.single.lastSyncedAt, syncedAt);
  });

  test('eliminar una playlist conserva las canciones del catálogo', () async {
    await playlists.add(_playlist());
    await playlists.remove('p1');

    expect(await playlists.fetchAll(), isEmpty);
    expect(await database.select(database.playlistTracks).get(), isEmpty);
    expect(await database.select(database.tracks).get(), hasLength(2));
  });

  test('markSynced actualiza la fecha de verificación', () async {
    await playlists.add(_playlist());
    final syncedAt = DateTime(2026, 5, 10, 9, 30);

    await playlists.markSynced('p1', at: syncedAt);

    final stored = await playlists.fetchAll();
    expect(stored.single.lastSyncedAt, syncedAt);
  });

  test('registra archivos locales y los expone en la biblioteca', () async {
    await library.registerLocalFile(
      id: 'f1',
      track: _trackA,
      path: '/music/t1.mp3',
      fileName: 't1.mp3',
      sizeBytes: 1024,
    );

    final localTracks = await library.fetchLocalTracks();

    expect(localTracks, hasLength(1));
    expect(localTracks.single.id, 't1');
    expect(localTracks.single.title, 'Midnight Drive');
  });

  test('el historial se ordena de más reciente a más antiguo', () async {
    await history.add(
      HistoryEntry(
        id: 'h1',
        type: HistoryType.verification,
        title: 'Antigua',
        subtitle: 'ayer',
        timestamp: DateTime(2026, 1, 1),
        status: HistoryStatus.success,
      ),
    );
    await history.add(
      HistoryEntry(
        id: 'h2',
        type: HistoryType.download,
        title: 'Reciente',
        subtitle: 'hoy',
        timestamp: DateTime(2026, 1, 2),
        status: HistoryStatus.partial,
      ),
    );

    final entries = await history.watchAll().first;

    expect(entries.map((entry) => entry.id), ['h2', 'h1']);
  });

  test('seedDemoData carga playlists, biblioteca e historial', () async {
    await seedDemoData(database);

    final storedPlaylists = await playlists.fetchAll();
    final localTracks = await library.fetchLocalTracks();
    final entries = await history.watchAll().first;

    expect(storedPlaylists, hasLength(3));
    expect(localTracks, hasLength(mockLibraryTracks.length));
    expect(entries, isNotEmpty);
  });
}
