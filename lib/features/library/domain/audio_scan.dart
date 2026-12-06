import '../../../core/domain/track.dart';

/// Archivo de audio descubierto por la fuente del dispositivo (MediaStore),
/// antes de leer sus etiquetas con `audio_metadata_reader`.
class AudioFileCandidate {
  const AudioFileCandidate({
    required this.path,
    required this.fileName,
    this.sizeBytes = 0,
    this.title,
    this.artist,
    this.album,
    this.duration,
  });

  final String path;
  final String fileName;
  final int sizeBytes;
  final String? title;
  final String? artist;
  final String? album;
  final Duration? duration;
}

/// Campos de metadatos leídos directamente del archivo.
class AudioTagData {
  const AudioTagData({this.title, this.artist, this.album, this.duration});

  final String? title;
  final String? artist;
  final String? album;
  final Duration? duration;
}

/// Canción y archivo listos para persistir tras combinar MediaStore con las
/// etiquetas del archivo.
class ScannedAudioTrack {
  const ScannedAudioTrack({
    required this.track,
    required this.path,
    required this.fileName,
    required this.sizeBytes,
  });

  final Track track;
  final String path;
  final String fileName;
  final int sizeBytes;
}

class LibrarySnapshotResult {
  const LibrarySnapshotResult({
    required this.added,
    required this.updated,
    required this.removed,
  });

  final int added;
  final int updated;
  final int removed;
}

class LibraryScanResult {
  const LibraryScanResult({
    required this.scanned,
    required this.added,
    required this.updated,
    required this.removed,
    required this.duplicateGroups,
    required this.scannedAt,
  });

  final int scanned;
  final int added;
  final int updated;
  final int removed;
  final int duplicateGroups;
  final DateTime scannedAt;
}

class LocalFileEntry {
  const LocalFileEntry({
    required this.id,
    required this.path,
    required this.fileName,
    required this.sizeBytes,
    required this.track,
  });

  final String id;
  final String path;
  final String fileName;
  final int sizeBytes;
  final Track track;
}

/// Varias copias locales de la misma canción (mismo título y artista
/// normalizados).
class DuplicateGroup {
  const DuplicateGroup({
    required this.key,
    required this.title,
    required this.artist,
    required this.files,
  });

  final String key;
  final String title;
  final String artist;
  final List<LocalFileEntry> files;
}
