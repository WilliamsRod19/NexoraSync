import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexorasync/core/domain/track.dart';
import 'package:nexorasync/data/database/app_database.dart';
import 'package:nexorasync/features/playlists/data/playlist_repository.dart';
import 'package:nexorasync/features/playlists/data/youtube/youtube_api.dart';
import 'package:nexorasync/features/playlists/domain/playlist_import_exception.dart';
import 'package:nexorasync/features/playlists/presentation/providers/playlist_import_providers.dart';

import '../../helpers/test_app.dart';

class _FakeSource implements YouTubePlaylistSource {
  _FakeSource({this.result, this.error});

  final ImportedPlaylist? result;
  final PlaylistImportException? error;

  @override
  Future<ImportedPlaylist> fetch(String playlistId) async {
    if (error != null) throw error!;
    return result!;
  }
}

const _tracks = [
  Track(
    id: 'yt-a',
    title: 'Midnight Drive',
    artist: 'The Night Owls',
    album: 'Playlist de prueba',
    duration: Duration(minutes: 3, seconds: 42),
  ),
  Track(
    id: 'yt-b',
    title: 'Neon Sky',
    artist: 'Lumen',
    album: 'Playlist de prueba',
    duration: Duration(minutes: 3, seconds: 18),
  ),
];

void main() {
  late AppDatabase database;

  setUp(() async {
    database = await createTestDatabase();
  });

  tearDown(() async {
    await database.close();
  });

  testWidgets('valida la URL antes de consultar YouTube', (tester) async {
    await pumpTestApp(
      tester,
      database,
      overrides: [
        youtubePlaylistSourceProvider.overrideWithValue(
          _FakeSource(
            result: const ImportedPlaylist(
              title: 'Playlist de prueba',
              tracks: _tracks,
            ),
          ),
        ),
      ],
    );

    await tester.tap(find.text('Agregar'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'no-es-url');
    await tester.tap(find.text('Vincular playlist'));
    await tester.pumpAndSettle();

    expect(
      find.text('Ingresá una URL válida de YouTube o Spotify.'),
      findsOneWidget,
    );
  });

  testWidgets('importa y guarda una playlist de YouTube', (tester) async {
    await pumpTestApp(
      tester,
      database,
      overrides: [
        youtubePlaylistSourceProvider.overrideWithValue(
          _FakeSource(
            result: const ImportedPlaylist(
              title: 'Playlist de prueba',
              tracks: _tracks,
            ),
          ),
        ),
      ],
    );

    await tester.tap(find.text('Agregar'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField),
      'https://www.youtube.com/playlist?list=PLabc',
    );
    await tester.tap(find.text('Vincular playlist'));
    await tester.pumpAndSettle();

    expect(find.text('Playlist de prueba'), findsOneWidget);

    final stored = await PlaylistRepository(database).fetchAll();
    final imported = stored.where(
      (playlist) => playlist.name == 'Playlist de prueba',
    );
    expect(imported, hasLength(1));
    expect(imported.single.trackCount, 2);
    expect(imported.single.lastSyncedAt, isNotNull);
  });

  testWidgets('muestra el error de YouTube sin cerrar el panel', (
    tester,
  ) async {
    await pumpTestApp(
      tester,
      database,
      overrides: [
        youtubePlaylistSourceProvider.overrideWithValue(
          _FakeSource(
            error: const PlaylistImportException('Cuota diaria agotada.'),
          ),
        ),
      ],
    );

    await tester.tap(find.text('Agregar'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField),
      'https://www.youtube.com/playlist?list=PLabc',
    );
    await tester.tap(find.text('Vincular playlist'));
    await tester.pumpAndSettle();

    expect(find.text('Cuota diaria agotada.'), findsOneWidget);
    expect(find.text('Vincular playlist'), findsOneWidget);
  });
}
