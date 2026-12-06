import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/track.dart';
import '../../../core/utils/track_matching.dart';
import '../../../data/database/app_database.dart';
import '../../../data/database/database_provider.dart';
import '../../../data/database/mappers.dart';
import '../domain/audio_scan.dart';
import '../domain/library_folder.dart';
import '../domain/local_ids.dart';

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

  Stream<List<DuplicateGroup>> watchDuplicateGroups() {
    return _duplicateRows().watch().map(_buildDuplicateGroups);
  }

  Future<List<DuplicateGroup>> findDuplicateGroups() async {
    return _buildDuplicateGroups(await _duplicateRows().get());
  }

  /// Reemplaza el registro local con el resultado de un escaneo acotado a
  /// [folder]. Se quitan de la base los registros que quedaron fuera de la
  /// carpeta o cuyo archivo ya no existe en disco. Nunca se borran archivos
  /// físicos. Los archivos propios de la app que todavía no fueron indexados
  /// se conservan si siguen existiendo dentro de la carpeta.
  Future<LibrarySnapshotResult> replaceLibrarySnapshot(
    List<ScannedAudioTrack> scanned, {
    required LibraryFolder folder,
  }) async {
    final incoming = <String, ScannedAudioTrack>{
      for (final item in scanned) item.path: item,
    };
    final current = incoming.values.toList();
    final existing = await _db.select(_db.localFiles).get();
    final existingTracks = await _db.select(_db.tracks).get();
    final fileByPath = {for (final file in existing) file.path: file};
    final trackById = {for (final track in existingTracks) track.id: track};

    final removed = <LocalFileRow>[];
    for (final file in existing) {
      if (incoming.containsKey(file.path)) continue;
      if (folder.containsPath(file.path) && await File(file.path).exists()) {
        continue;
      }
      removed.add(file);
    }

    var added = 0;
    var updated = 0;
    for (final item in current) {
      final file = fileByPath[item.path];
      if (file == null) {
        added++;
        continue;
      }

      final existingTrack = file.trackId == null
          ? null
          : trackById[file.trackId];
      final changed =
          existingTrack == null ||
          file.fileName != item.fileName ||
          file.sizeBytes != item.sizeBytes ||
          existingTrack.title != item.track.title ||
          existingTrack.artist != item.track.artist ||
          existingTrack.album != item.track.album ||
          existingTrack.durationMs != item.track.duration.inMilliseconds;
      if (changed) updated++;
    }

    await _db.transaction(() async {
      await _db.batch((batch) {
        for (final item in current) {
          final track = item.track;
          batch.insert(
            _db.tracks,
            trackCompanion(track),
            onConflict: DoUpdate(
              (_) => TracksCompanion(
                title: Value(track.title),
                artist: Value(track.artist),
                album: Value(track.album),
                durationMs: Value(track.duration.inMilliseconds),
              ),
            ),
          );
          batch.insert(
            _db.localFiles,
            LocalFilesCompanion.insert(
              id: localFileIdForPath(item.path),
              trackId: Value(track.id),
              path: item.path,
              fileName: item.fileName,
              sizeBytes: Value(item.sizeBytes),
            ),
            onConflict: DoUpdate(
              (_) => LocalFilesCompanion(
                trackId: Value(track.id),
                fileName: Value(item.fileName),
                sizeBytes: Value(item.sizeBytes),
              ),
              target: [_db.localFiles.path],
            ),
          );
        }
        for (final file in removed) {
          batch.delete(_db.localFiles, file);
        }
      });

      await _deleteOrphanTracks();
    });

    return LibrarySnapshotResult(
      added: added,
      updated: updated,
      removed: removed.length,
    );
  }

  /// Quita de la base los registros que quedaron fuera de [folder]. Se usa al
  /// cambiar de carpeta para no arrastrar audios de otras ubicaciones (por
  /// ejemplo, los de WhatsApp). No toca ningún archivo del dispositivo.
  Future<int> pruneOutsideFolder(LibraryFolder folder) async {
    final existing = await _db.select(_db.localFiles).get();
    final outside = existing
        .where((file) => !folder.containsPath(file.path))
        .toList();
    if (outside.isEmpty) return 0;

    await _db.transaction(() async {
      await _db.batch((batch) {
        for (final file in outside) {
          batch.delete(_db.localFiles, file);
        }
      });
      await _deleteOrphanTracks();
    });
    return outside.length;
  }

  Future<void> _deleteOrphanTracks() async {
    await _db.customStatement(
      'DELETE FROM tracks WHERE '
      'id NOT IN (SELECT track_id FROM local_files WHERE track_id IS NOT NULL) '
      'AND id NOT IN (SELECT track_id FROM playlist_tracks)',
    );
  }

  Selectable<TypedResult> _duplicateRows() {
    return _db.select(_db.localFiles).join([
      innerJoin(_db.tracks, _db.tracks.id.equalsExp(_db.localFiles.trackId)),
    ])..orderBy([
      OrderingTerm.asc(_db.tracks.title),
      OrderingTerm.asc(_db.tracks.artist),
      OrderingTerm.asc(_db.localFiles.path),
    ]);
  }

  List<DuplicateGroup> _buildDuplicateGroups(List<TypedResult> rows) {
    final filesByKey = <String, List<LocalFileEntry>>{};

    for (final row in rows) {
      final file = row.readTable(_db.localFiles);
      final track = row.readTable(_db.tracks).toDomain();
      final key = trackMatchKey(title: track.title, artist: track.artist);
      filesByKey
          .putIfAbsent(key, () => [])
          .add(
            LocalFileEntry(
              id: file.id,
              path: file.path,
              fileName: file.fileName,
              sizeBytes: file.sizeBytes,
              track: track,
            ),
          );
    }

    final groups = <DuplicateGroup>[];
    for (final entry in filesByKey.entries) {
      if (entry.value.length < 2) continue;
      final files = entry.value
        ..sort(
          (a, b) =>
              a.fileName.toLowerCase().compareTo(b.fileName.toLowerCase()),
        );
      groups.add(
        DuplicateGroup(
          key: entry.key,
          title: files.first.track.title,
          artist: files.first.track.artist,
          files: files,
        ),
      );
    }

    groups.sort((a, b) {
      final byTitle = a.title.toLowerCase().compareTo(b.title.toLowerCase());
      if (byTitle != 0) return byTitle;
      return a.artist.toLowerCase().compareTo(b.artist.toLowerCase());
    });
    return groups;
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
