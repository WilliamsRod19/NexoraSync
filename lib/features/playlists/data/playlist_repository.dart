import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/track.dart';
import '../../../data/database/app_database.dart';
import '../../../data/database/database_provider.dart';
import '../../../data/database/mappers.dart';
import '../domain/playlist.dart';

final playlistRepositoryProvider = Provider<PlaylistRepository>((ref) {
  return PlaylistRepository(ref.watch(databaseProvider));
});

class PlaylistRepository {
  PlaylistRepository(this._db);

  final AppDatabase _db;

  Stream<List<Playlist>> watchAll() {
    final query =
        _db.select(_db.playlists).join([
          leftOuterJoin(
            _db.playlistTracks,
            _db.playlistTracks.playlistId.equalsExp(_db.playlists.id),
          ),
          leftOuterJoin(
            _db.tracks,
            _db.tracks.id.equalsExp(_db.playlistTracks.trackId),
          ),
        ])..orderBy([
          OrderingTerm.asc(_db.playlists.createdAt),
          OrderingTerm.asc(_db.playlists.name),
          OrderingTerm.asc(_db.playlistTracks.position),
        ]);

    return query.watch().map(_mapRows);
  }

  Future<List<Playlist>> fetchAll() async => _mapRows(await _queryRows().get());

  Future<void> add(Playlist playlist) async {
    await _db.transaction(() async {
      await _db
          .into(_db.playlists)
          .insert(
            PlaylistsCompanion.insert(
              id: playlist.id,
              name: playlist.name,
              url: playlist.url,
              platform: playlist.platform.name,
              lastSyncedAt: Value(playlist.lastSyncedAt),
            ),
            mode: InsertMode.insertOrReplace,
          );
      await _replaceTracks(playlist.id, playlist.tracks);
    });
  }

  Future<void> remove(String id) async {
    await (_db.delete(_db.playlists)..where((row) => row.id.equals(id))).go();
  }

  Future<void> markSynced(String id, {DateTime? at}) async {
    await (_db.update(_db.playlists)..where((row) => row.id.equals(id))).write(
      PlaylistsCompanion(lastSyncedAt: Value(at ?? DateTime.now())),
    );
  }

  Future<void> updateTracks(String id, List<Track> tracks) async {
    await _db.transaction(() => _replaceTracks(id, tracks));
  }

  Future<void> _replaceTracks(String playlistId, List<Track> tracks) async {
    await (_db.delete(
      _db.playlistTracks,
    )..where((row) => row.playlistId.equals(playlistId))).go();

    if (tracks.isEmpty) return;

    await _db.batch((batch) {
      batch.insertAll(_db.tracks, [
        for (final track in tracks) trackCompanion(track),
      ], mode: InsertMode.insertOrIgnore);
      batch.insertAll(_db.playlistTracks, [
        for (var index = 0; index < tracks.length; index++)
          PlaylistTracksCompanion.insert(
            playlistId: playlistId,
            trackId: tracks[index].id,
            position: index,
          ),
      ]);
    });
  }

  Selectable<TypedResult> _queryRows() {
    return _db.select(_db.playlists).join([
      leftOuterJoin(
        _db.playlistTracks,
        _db.playlistTracks.playlistId.equalsExp(_db.playlists.id),
      ),
      leftOuterJoin(
        _db.tracks,
        _db.tracks.id.equalsExp(_db.playlistTracks.trackId),
      ),
    ])..orderBy([
      OrderingTerm.asc(_db.playlists.createdAt),
      OrderingTerm.asc(_db.playlists.name),
      OrderingTerm.asc(_db.playlistTracks.position),
    ]);
  }

  List<Playlist> _mapRows(List<TypedResult> rows) {
    final builders = <String, _PlaylistBuilder>{};

    for (final row in rows) {
      final playlistRow = row.readTable(_db.playlists);
      final builder = builders.putIfAbsent(
        playlistRow.id,
        () => _PlaylistBuilder(playlistRow),
      );
      final trackRow = row.readTableOrNull(_db.tracks);
      if (trackRow != null) builder.tracks.add(trackRow.toDomain());
    }

    return [for (final builder in builders.values) builder.toDomain()];
  }
}

class _PlaylistBuilder {
  _PlaylistBuilder(this.row);

  final PlaylistRow row;
  final List<Track> tracks = [];

  Playlist toDomain() => Playlist(
    id: row.id,
    name: row.name,
    url: row.url,
    platform: MusicPlatform.values.firstWhere(
      (platform) => platform.name == row.platform,
      orElse: () => MusicPlatform.unknown,
    ),
    tracks: List.unmodifiable(tracks),
    lastSyncedAt: row.lastSyncedAt,
  );
}
