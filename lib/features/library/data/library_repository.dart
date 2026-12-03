import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/track.dart';
import '../../../data/database/app_database.dart';
import '../../../data/database/database_provider.dart';
import '../../../data/database/mappers.dart';

final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  return LibraryRepository(ref.watch(databaseProvider));
});

class LibraryRepository {
  LibraryRepository(this._db);

  final AppDatabase _db;

  Stream<List<Track>> watchLocalTracks() {
    final query =
        _db.select(_db.tracks).join([
          innerJoin(
            _db.localFiles,
            _db.localFiles.trackId.equalsExp(_db.tracks.id),
          ),
        ])..orderBy([
          OrderingTerm.asc(_db.tracks.title),
          OrderingTerm.asc(_db.tracks.artist),
        ]);

    return query.watch().map((rows) {
      final byId = <String, Track>{};
      for (final row in rows) {
        final track = row.readTable(_db.tracks).toDomain();
        byId[track.id] = track;
      }
      return byId.values.toList();
    });
  }

  Stream<List<LocalFileRow>> watchLocalFiles() {
    final query = _db.select(_db.localFiles)
      ..orderBy([(row) => OrderingTerm.desc(row.addedAt)]);
    return query.watch();
  }

  Future<List<Track>> fetchLocalTracks() async {
    final query = _db.select(_db.tracks).join([
      innerJoin(
        _db.localFiles,
        _db.localFiles.trackId.equalsExp(_db.tracks.id),
      ),
    ]);
    final byId = <String, Track>{};
    for (final row in await query.get()) {
      final track = row.readTable(_db.tracks).toDomain();
      byId[track.id] = track;
    }
    return byId.values.toList();
  }

  Future<void> registerLocalFile({
    required String id,
    required Track track,
    required String path,
    required String fileName,
    int sizeBytes = 0,
  }) async {
    await _db.transaction(() async {
      await _db
          .into(_db.tracks)
          .insert(trackCompanion(track), mode: InsertMode.insertOrIgnore);
      await _db
          .into(_db.localFiles)
          .insert(
            LocalFilesCompanion.insert(
              id: id,
              trackId: Value(track.id),
              path: path,
              fileName: fileName,
              sizeBytes: Value(sizeBytes),
            ),
            mode: InsertMode.insertOrReplace,
          );
    });
  }

  Future<void> removeLocalFile(String id) async {
    await (_db.delete(_db.localFiles)..where((row) => row.id.equals(id))).go();
  }
}
