import '../../../features/history/data/history_repository.dart';
import '../../../features/library/data/library_repository.dart';
import '../../../features/playlists/data/playlist_repository.dart';
import '../../mock/mock_data.dart';
import '../app_database.dart';

/// Carga datos de demostración para revisar la UI mientras no existen
/// funciones reales de importación y escaneo.
Future<void> seedDemoData(AppDatabase db) async {
  final playlists = PlaylistRepository(db);
  final library = LibraryRepository(db);
  final history = HistoryRepository(db);

  for (final playlist in buildMockPlaylists()) {
    await playlists.add(playlist);
  }

  for (final track in mockLibraryTracks) {
    final fileName = _fileNameFor(track.artist, track.title);
    await library.registerLocalFile(
      id: 'f-${track.id}',
      track: track,
      path: '/storage/emulated/0/Music/NexoraSync/$fileName',
      fileName: fileName,
      sizeBytes: track.duration.inSeconds * 32000,
    );
  }

  for (final entry in buildMockHistory()) {
    await history.add(entry);
  }
}

Future<bool> seedDemoDataIfEmpty(AppDatabase db) async {
  final hasPlaylists = (await db.select(db.playlists).get()).isNotEmpty;
  if (hasPlaylists) return false;

  final hasHistory = (await db.select(db.syncHistoryEntries).get()).isNotEmpty;
  if (hasHistory) return false;

  await seedDemoData(db);
  return true;
}

String _fileNameFor(String artist, String title) {
  final safe = '$artist - $title'
      .replaceAll(RegExp(r'[^\w\s-]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return '$safe.mp3';
}
