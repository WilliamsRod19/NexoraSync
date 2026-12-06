import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/app_database.dart';
import '../../../data/database/database_provider.dart';
import '../domain/library_folder.dart';

final libraryFolderRepositoryProvider = Provider<LibraryFolderRepository>((
  ref,
) {
  return LibraryFolderRepository(ref.watch(databaseProvider));
});

/// Persiste la carpeta elegida como pares clave/valor en `app_settings`.
class LibraryFolderRepository {
  LibraryFolderRepository(this._db);

  final AppDatabase _db;

  static const _volumeKey = 'library_folder.volume';
  static const _relativePathKey = 'library_folder.relative_path';
  static const _treeUriKey = 'library_folder.tree_uri';
  static const _displayNameKey = 'library_folder.display_name';
  static const _pathKey = 'library_folder.path';

  Future<LibraryFolder?> read() async {
    final rows = await _db.select(_db.appSettings).get();
    final values = {for (final row in rows) row.key: row.value};

    final volume = values[_volumeKey];
    final relativePath = values[_relativePathKey];
    final treeUri = values[_treeUriKey];
    if (volume == null ||
        volume.isEmpty ||
        relativePath == null ||
        relativePath.isEmpty ||
        treeUri == null ||
        treeUri.isEmpty) {
      return null;
    }

    return LibraryFolder(
      volume: volume,
      relativePath: relativePath,
      treeUri: treeUri,
      displayName: values[_displayNameKey]?.trim().isNotEmpty == true
          ? values[_displayNameKey]!.trim()
          : 'Carpeta',
      path: values[_pathKey] ?? '',
    );
  }

  Future<void> save(LibraryFolder folder) async {
    final values = <String, String>{
      _volumeKey: folder.volume,
      _relativePathKey: folder.relativePath,
      _treeUriKey: folder.treeUri,
      _displayNameKey: folder.displayName,
      _pathKey: folder.path,
    };

    await _db.batch((batch) {
      for (final entry in values.entries) {
        batch.insert(
          _db.appSettings,
          AppSettingsCompanion.insert(key: entry.key, value: entry.value),
          onConflict: DoUpdate(
            (_) => AppSettingsCompanion(value: Value(entry.value)),
          ),
        );
      }
    });
  }

  Future<void> clear() async {
    await (_db.delete(_db.appSettings)..where(
          (row) => row.key.isIn(const [
            _volumeKey,
            _relativePathKey,
            _treeUriKey,
            _displayNameKey,
            _pathKey,
          ]),
        ))
        .go();
  }
}
