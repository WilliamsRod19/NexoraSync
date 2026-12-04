import 'package:dio/dio.dart';

import '../../../../core/domain/track.dart';
import '../../domain/playlist_import_exception.dart';

class ImportedPlaylist {
  const ImportedPlaylist({required this.title, required this.tracks});

  final String title;
  final List<Track> tracks;
}

/// Fuente de playlists. Permite inyectar una implementación falsa en tests.
abstract interface class YouTubePlaylistSource {
  Future<ImportedPlaylist> fetch(String playlistId);
}

class YouTubeApiClient implements YouTubePlaylistSource {
  YouTubeApiClient(this._apiKey, {Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: _baseUrl,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 20),
            ),
          );

  static const _baseUrl = 'https://www.googleapis.com/youtube/v3';
  static const _maxPages = 40;

  final String _apiKey;
  final Dio _dio;

  @override
  Future<ImportedPlaylist> fetch(String playlistId) async {
    if (_apiKey.trim().isEmpty) {
      throw const PlaylistImportException(
        'Falta la API key de YouTube. Compilá con '
        '--dart-define=YOUTUBE_API_KEY=...',
      );
    }

    final info = await _get('/playlists', {
      'part': 'snippet',
      'id': playlistId,
    });
    final items = info['items'] as List? ?? const [];
    if (items.isEmpty) {
      throw const PlaylistImportException(
        'No se encontró la playlist. Verificá que sea pública o no listada.',
      );
    }

    final snippet = _asMap((items.first as Map)['snippet']);
    final title = (snippet?['title'] as String?)?.trim();
    final playlistTitle = (title == null || title.isEmpty)
        ? 'Playlist de YouTube'
        : title;

    final tracks = await _fetchTracks(playlistId, playlistTitle);
    return ImportedPlaylist(title: playlistTitle, tracks: tracks);
  }

  Future<List<Track>> _fetchTracks(String playlistId, String album) async {
    final order = <String>[];
    final snippets = <String, Map<String, dynamic>>{};
    String? pageToken;
    var pages = 0;

    do {
      final data = await _get('/playlistItems', {
        'part': 'snippet,contentDetails',
        'playlistId': playlistId,
        'maxResults': 50,
        'pageToken': ?pageToken,
      });

      for (final rawItem in data['items'] as List? ?? const []) {
        final item = _asMap(rawItem);
        if (item == null) continue;

        final snippet = _asMap(item['snippet']);
        final contentDetails = _asMap(item['contentDetails']);
        final resource = _asMap(snippet?['resourceId']);
        final videoId =
            (contentDetails?['videoId'] ?? resource?['videoId']) as String?;
        if (videoId == null || videoId.isEmpty) continue;

        final videoTitle = (snippet?['title'] as String?)?.trim() ?? '';
        if (videoTitle == 'Private video' || videoTitle == 'Deleted video') {
          continue;
        }

        if (snippets.containsKey(videoId)) continue;
        snippets[videoId] = snippet ?? const {};
        order.add(videoId);
      }

      pageToken = data['nextPageToken'] as String?;
      pages++;
    } while (pageToken != null && pages < _maxPages);

    if (order.isEmpty) return const [];

    final durations = await _fetchDurations(order);

    return [
      for (final videoId in order)
        Track(
          id: 'yt-$videoId',
          title: cleanVideoTitle(
            (snippets[videoId]?['title'] as String?) ?? 'Sin título',
          ),
          artist: cleanChannelName(
            (snippets[videoId]?['videoOwnerChannelTitle'] ??
                        snippets[videoId]?['channelTitle'])
                    as String? ??
                'Artista desconocido',
          ),
          album: album,
          duration: durations[videoId] ?? Duration.zero,
        ),
    ];
  }

  Future<Map<String, Duration>> _fetchDurations(List<String> videoIds) async {
    final durations = <String, Duration>{};

    for (var start = 0; start < videoIds.length; start += 50) {
      final end = (start + 50).clamp(0, videoIds.length);
      final chunk = videoIds.sublist(start, end);

      final data = await _get('/videos', {
        'part': 'contentDetails',
        'id': chunk.join(','),
      });

      for (final rawItem in data['items'] as List? ?? const []) {
        final item = _asMap(rawItem);
        if (item == null) continue;
        final id = item['id'] as String?;
        if (id == null) continue;
        final contentDetails = _asMap(item['contentDetails']);
        durations[id] = parseIsoDuration(
          contentDetails?['duration'] as String?,
        );
      }
    }

    return durations;
  }

  Future<Map<String, dynamic>> _get(
    String path,
    Map<String, dynamic> query,
  ) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: {...query, 'key': _apiKey},
      );
      return response.data ?? const {};
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  PlaylistImportException _mapError(DioException error) {
    final status = error.response?.statusCode;
    final reason = _errorReason(error.response?.data);

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return const PlaylistImportException(
        'No se pudo conectar con YouTube. Revisá tu conexión.',
      );
    }

    if (status == 400 && reason == 'keyInvalid') {
      return const PlaylistImportException(
        'La API key de YouTube no es válida.',
      );
    }
    if (status == 403) {
      if (reason == 'quotaExceeded') {
        return const PlaylistImportException(
          'Se agotó la cuota diaria de YouTube. Probá más tarde.',
        );
      }
      return const PlaylistImportException(
        'YouTube rechazó la consulta: revisá los permisos de la API key.',
      );
    }
    if (status == 404) {
      return const PlaylistImportException(
        'No se encontró la playlist en YouTube.',
      );
    }

    return PlaylistImportException(
      'No se pudo consultar YouTube (HTTP ${status ?? 'sin respuesta'}).',
    );
  }

  static String? _errorReason(Object? data) {
    final map = _asMap(data);
    final error = _asMap(map?['error']);
    final errors = error?['errors'];
    if (errors is List && errors.isNotEmpty) {
      return _asMap(errors.first)?['reason'] as String?;
    }
    return null;
  }
}

Map<String, dynamic>? _asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.cast<String, dynamic>();
  return null;
}

/// Convierte duraciones ISO 8601 de YouTube (`PT3M42S`) a [Duration].
Duration parseIsoDuration(String? value) {
  if (value == null || value.isEmpty) return Duration.zero;

  final match = RegExp(r'^P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?$')
      .firstMatch(value.trim());
  if (match == null) return Duration.zero;

  final days = int.tryParse(match.group(1) ?? '') ?? 0;
  final hours = int.tryParse(match.group(2) ?? '') ?? 0;
  final minutes = int.tryParse(match.group(3) ?? '') ?? 0;
  final seconds = int.tryParse(match.group(4) ?? '') ?? 0;

  return Duration(days: days, hours: hours, minutes: minutes, seconds: seconds);
}

/// Quita etiquetas habituales de YouTube ("(Official Video)", "[Lyric Video]").
String cleanVideoTitle(String raw) {
  var title = raw.trim();
  final tag = RegExp(
    r'[\(\[\{][^\)\]\}]*(official|oficial|video|audio|lyric|lyrics|letra|hd|4k|remaster|visualizer|en vivo|live)[^\)\]\}]*[\)\]\}]',
    caseSensitive: false,
  );

  title = title.replaceAll(tag, ' ');
  title = title.replaceAll(RegExp(r'\s+'), ' ').trim();
  title = title.replaceAll(RegExp(r'[\s\-–—|,]+$'), '').trim();

  return title.isEmpty ? raw.trim() : title;
}

/// Los canales automáticos de artistas se llaman "Artista - Topic".
String cleanChannelName(String raw) {
  var name = raw.trim();
  name = name.replaceAll(RegExp(r'\s*-\s*Topic$', caseSensitive: false), '');
  return name.trim();
}
