import '../../core/domain/track.dart';
import 'app_database.dart';

extension TrackRowMapper on TrackRow {
  Track toDomain() => Track(
    id: id,
    title: title,
    artist: artist,
    album: album,
    duration: Duration(milliseconds: durationMs),
  );
}

TracksCompanion trackCompanion(Track track) => TracksCompanion.insert(
  id: track.id,
  title: track.title,
  artist: track.artist,
  album: track.album,
  durationMs: track.duration.inMilliseconds,
);
