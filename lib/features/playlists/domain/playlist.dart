import '../../../core/domain/track.dart';

enum MusicPlatform { youtube, spotify, unknown }

extension MusicPlatformLabel on MusicPlatform {
  String get label => switch (this) {
    MusicPlatform.youtube => 'YouTube',
    MusicPlatform.spotify => 'Spotify',
    MusicPlatform.unknown => 'Desconocida',
  };
}

class Playlist {
  const Playlist({
    required this.id,
    required this.name,
    required this.url,
    required this.platform,
    required this.tracks,
    this.lastSyncedAt,
  });

  final String id;
  final String name;
  final String url;
  final MusicPlatform platform;
  final List<Track> tracks;
  final DateTime? lastSyncedAt;

  int get trackCount => tracks.length;

  Playlist copyWith({
    String? name,
    String? url,
    MusicPlatform? platform,
    List<Track>? tracks,
    DateTime? lastSyncedAt,
  }) {
    return Playlist(
      id: id,
      name: name ?? this.name,
      url: url ?? this.url,
      platform: platform ?? this.platform,
      tracks: tracks ?? this.tracks,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }
}

MusicPlatform detectPlatform(String rawUrl) {
  final uri = Uri.tryParse(rawUrl.trim());
  if (uri == null || !uri.hasScheme) return MusicPlatform.unknown;

  final host = uri.host.toLowerCase();
  if (host.contains('youtube.com') || host.contains('youtu.be')) {
    return MusicPlatform.youtube;
  }
  if (host.contains('spotify.com')) {
    return MusicPlatform.spotify;
  }
  return MusicPlatform.unknown;
}

bool isValidPlaylistUrl(String rawUrl) {
  final uri = Uri.tryParse(rawUrl.trim());
  if (uri == null ||
      !uri.hasScheme ||
      (uri.scheme != 'http' && uri.scheme != 'https')) {
    return false;
  }
  return detectPlatform(rawUrl) != MusicPlatform.unknown;
}

/// Devuelve el ID de la playlist de YouTube (`?list=...`) o `null` si la URL
/// no pertenece a YouTube o no incluye ese parámetro.
String? extractYouTubePlaylistId(String rawUrl) {
  if (detectPlatform(rawUrl) != MusicPlatform.youtube) return null;

  final uri = Uri.tryParse(rawUrl.trim());
  if (uri == null) return null;

  final id = uri.queryParameters['list']?.trim();
  if (id == null || id.isEmpty) return null;
  return id;
}
