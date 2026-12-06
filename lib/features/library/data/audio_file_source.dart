import 'package:flutter/services.dart';

import '../domain/audio_scan.dart';
import '../domain/library_folder.dart';

abstract interface class AudioFileSource {
  Future<List<AudioFileCandidate>> listAudioFiles(LibraryFolder folder);
}

/// Obtiene los audios de la carpeta elegida mediante MediaStore. La consulta
/// nativa está en `MainActivity.kt` y corre fuera del hilo principal.
class MediaStoreAudioFileSource implements AudioFileSource {
  const MediaStoreAudioFileSource();

  static const _channel = MethodChannel('nexorasync/audio_library');

  @override
  Future<List<AudioFileCandidate>> listAudioFiles(LibraryFolder folder) async {
    final raw = await _channel.invokeMethod<List<Object?>>('listAudioFiles', {
      'volume': folder.volume,
      'relativePath': folder.relativePath,
      'absolutePath': folder.path,
    });
    final candidates = <String, AudioFileCandidate>{};

    for (final item in raw ?? const <Object?>[]) {
      if (item is! Map) continue;
      final map = Map<Object?, Object?>.from(item);
      final path = (map['path'] as String?)?.trim();
      if (path == null || path.isEmpty) continue;

      final fileName = (map['fileName'] as String?)?.trim();
      final durationMs = map['durationMs'] as int? ?? 0;
      candidates[path] = AudioFileCandidate(
        path: path,
        fileName: fileName == null || fileName.isEmpty
            ? path.split('/').last
            : fileName,
        sizeBytes: map['sizeBytes'] as int? ?? 0,
        title: map['title'] as String?,
        artist: map['artist'] as String?,
        album: map['album'] as String?,
        duration: durationMs > 0 ? Duration(milliseconds: durationMs) : null,
      );
    }

    return candidates.values.toList();
  }
}
