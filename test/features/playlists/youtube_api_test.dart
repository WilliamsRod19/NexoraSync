import 'package:flutter_test/flutter_test.dart';
import 'package:nexorasync/features/playlists/data/youtube/youtube_api.dart';
import 'package:nexorasync/features/playlists/domain/playlist.dart';

void main() {
  group('extractYouTubePlaylistId', () {
    test('lee el parámetro list de distintos formatos', () {
      expect(
        extractYouTubePlaylistId('https://www.youtube.com/playlist?list=PL123'),
        'PL123',
      );
      expect(
        extractYouTubePlaylistId(
          'https://music.youtube.com/playlist?list=PL456',
        ),
        'PL456',
      );
      expect(
        extractYouTubePlaylistId('https://youtu.be/video?list=PL789'),
        'PL789',
      );
      expect(
        extractYouTubePlaylistId(
          'https://www.youtube.com/watch?v=abc&list=PL000',
        ),
        'PL000',
      );
    });

    test('devuelve null sin playlist o en otras plataformas', () {
      expect(
        extractYouTubePlaylistId('https://www.youtube.com/watch?v=abc'),
        isNull,
      );
      expect(
        extractYouTubePlaylistId('https://open.spotify.com/playlist/123'),
        isNull,
      );
      expect(extractYouTubePlaylistId('no-es-url'), isNull);
    });
  });

  group('parseIsoDuration', () {
    test('convierte duraciones ISO 8601', () {
      expect(
        parseIsoDuration('PT3M42S'),
        const Duration(minutes: 3, seconds: 42),
      );
      expect(
        parseIsoDuration('PT1H2M3S'),
        const Duration(hours: 1, minutes: 2, seconds: 3),
      );
      expect(parseIsoDuration('P1DT1H'), const Duration(days: 1, hours: 1));
      expect(parseIsoDuration('PT45S'), const Duration(seconds: 45));
    });

    test('devuelve cero ante valores inválidos', () {
      expect(parseIsoDuration(null), Duration.zero);
      expect(parseIsoDuration(''), Duration.zero);
      expect(parseIsoDuration('3:42'), Duration.zero);
    });
  });

  group('limpieza de metadatos', () {
    test('quita etiquetas habituales del título', () {
      expect(
        cleanVideoTitle('Midnight Drive (Official Video)'),
        'Midnight Drive',
      );
      expect(cleanVideoTitle('[Lyric Video] Neon Sky'), 'Neon Sky');
      expect(cleanVideoTitle('Static Hearts'), 'Static Hearts');
    });

    test('quita el sufijo Topic de los canales automáticos', () {
      expect(cleanChannelName('Daft Punk - Topic'), 'Daft Punk');
      expect(cleanChannelName('Lumen'), 'Lumen');
    });
  });
}
