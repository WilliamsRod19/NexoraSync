import '../../core/domain/track.dart';
import '../../features/downloads/domain/download_task.dart';
import '../../features/history/domain/history_entry.dart';
import '../../features/playlists/domain/playlist.dart';

const _midnightDrive = Track(
  id: 't1',
  title: 'Midnight Drive',
  artist: 'The Night Owls',
  album: 'After Hours',
  duration: Duration(minutes: 3, seconds: 42),
);

const _neonSky = Track(
  id: 't2',
  title: 'Neon Sky',
  artist: 'Lumen',
  album: 'City Pop',
  duration: Duration(minutes: 3, seconds: 18),
);

const _paperPlanes = Track(
  id: 't3',
  title: 'Paper Planes',
  artist: 'Mara Vale',
  album: 'Paper Planes',
  duration: Duration(minutes: 4, seconds: 5),
);

const _goldenHour = Track(
  id: 't4',
  title: 'Golden Hour',
  artist: 'June & The Tide',
  album: 'Sunroom',
  duration: Duration(minutes: 3, seconds: 55),
);

const _staticHearts = Track(
  id: 't5',
  title: 'Static Hearts',
  artist: 'The Night Owls',
  album: 'After Hours',
  duration: Duration(minutes: 3, seconds: 27),
);

const _slowMotion = Track(
  id: 't6',
  title: 'Slow Motion',
  artist: 'Lumen',
  album: 'City Pop',
  duration: Duration(minutes: 4, seconds: 12),
);

const _oceanLines = Track(
  id: 't7',
  title: 'Ocean Lines',
  artist: 'June & The Tide',
  album: 'Sunroom',
  duration: Duration(minutes: 3, seconds: 36),
);

const _cityLights = Track(
  id: 't8',
  title: 'City Lights',
  artist: 'Nova Lane',
  album: 'Nightfall',
  duration: Duration(minutes: 3, seconds: 49),
);

const _velvetMorning = Track(
  id: 't9',
  title: 'Velvet Morning',
  artist: 'Mara Vale',
  album: 'Paper Planes',
  duration: Duration(minutes: 4, seconds: 21),
);

const _runaway = Track(
  id: 't10',
  title: 'Runaway',
  artist: 'Nova Lane',
  album: 'Nightfall',
  duration: Duration(minutes: 3, seconds: 12),
);

const _parallelLines = Track(
  id: 't11',
  title: 'Parallel Lines',
  artist: 'Static Bloom',
  album: 'Signals',
  duration: Duration(minutes: 4, seconds: 8),
);

const _homeAgain = Track(
  id: 't12',
  title: 'Home Again',
  artist: 'June & The Tide',
  album: 'Sunroom',
  duration: Duration(minutes: 3, seconds: 44),
);

const _echoes = Track(
  id: 't13',
  title: 'Echoes',
  artist: 'Static Bloom',
  album: 'Signals',
  duration: Duration(minutes: 4, seconds: 33),
);

const _daydream = Track(
  id: 't14',
  title: 'Daydream',
  artist: 'Lumen',
  album: 'City Pop',
  duration: Duration(minutes: 3, seconds: 29),
);

const _northStar = Track(
  id: 't15',
  title: 'North Star',
  artist: 'Nova Lane',
  album: 'Nightfall',
  duration: Duration(minutes: 4, seconds: 2),
);

const mockLibraryTracks = <Track>[
  _midnightDrive,
  _paperPlanes,
  _staticHearts,
  _slowMotion,
  _cityLights,
  _runaway,
  _homeAgain,
  _daydream,
];

List<Playlist> buildMockPlaylists() {
  final now = DateTime.now();
  return [
    Playlist(
      id: 'p1',
      name: 'Road Trip',
      url: 'https://www.youtube.com/playlist?list=road-trip',
      platform: MusicPlatform.youtube,
      tracks: const [
        _midnightDrive,
        _neonSky,
        _goldenHour,
        _oceanLines,
        _runaway,
        _echoes,
      ],
      lastSyncedAt: now.subtract(const Duration(days: 2)),
    ),
    Playlist(
      id: 'p2',
      name: 'Focus Sessions',
      url: 'https://open.spotify.com/playlist/focus-sessions',
      platform: MusicPlatform.spotify,
      tracks: const [_paperPlanes, _slowMotion, _cityLights, _parallelLines],
      lastSyncedAt: now.subtract(const Duration(days: 5)),
    ),
    Playlist(
      id: 'p3',
      name: 'Favorites 2026',
      url: 'https://www.youtube.com/playlist?list=favorites-2026',
      platform: MusicPlatform.youtube,
      tracks: const [
        _staticHearts,
        _velvetMorning,
        _homeAgain,
        _daydream,
        _northStar,
      ],
    ),
  ];
}

List<DownloadTask> buildMockDownloads() {
  return const [
    DownloadTask(
      id: 'd1',
      track: _neonSky,
      status: DownloadStatus.downloading,
      progress: 0.42,
    ),
    DownloadTask(
      id: 'd2',
      track: _goldenHour,
      status: DownloadStatus.downloading,
      progress: 0.78,
    ),
    DownloadTask(id: 'd3', track: _oceanLines, status: DownloadStatus.queued),
    DownloadTask(
      id: 'd4',
      track: _echoes,
      status: DownloadStatus.paused,
      progress: 0.31,
    ),
    DownloadTask(
      id: 'd5',
      track: _velvetMorning,
      status: DownloadStatus.completed,
      progress: 1,
    ),
    DownloadTask(
      id: 'd6',
      track: _northStar,
      status: DownloadStatus.failed,
      progress: 0.58,
      error: 'No se pudo conectar con la fuente',
    ),
  ];
}

List<HistoryEntry> buildMockHistory() {
  final now = DateTime.now();
  return [
    HistoryEntry(
      id: 'h1',
      type: HistoryType.verification,
      title: 'Verificación completada',
      subtitle: '3 playlists · 7 canciones faltantes',
      timestamp: now.subtract(const Duration(hours: 2)),
      status: HistoryStatus.partial,
    ),
    HistoryEntry(
      id: 'h2',
      type: HistoryType.download,
      title: 'Descarga completada',
      subtitle: '3 canciones · 1 con error',
      timestamp: now.subtract(const Duration(hours: 1, minutes: 50)),
      status: HistoryStatus.partial,
    ),
    HistoryEntry(
      id: 'h3',
      type: HistoryType.verification,
      title: 'Verificación completada',
      subtitle: '2 playlists · todo sincronizado',
      timestamp: now.subtract(const Duration(days: 1)),
      status: HistoryStatus.success,
    ),
    HistoryEntry(
      id: 'h4',
      type: HistoryType.download,
      title: 'Descarga fallida',
      subtitle: '1 canción · error de red',
      timestamp: now.subtract(const Duration(days: 3)),
      status: HistoryStatus.failed,
    ),
  ];
}
