import 'dart:io';
import 'dart:isolate';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';

import '../domain/audio_scan.dart';

typedef AudioMetadataBatchReader = Future<Map<String, AudioTagData>> Function(
  List<AudioFileCandidate> files,
);

/// Lee las etiquetas en un isolate para no bloquear la interfaz. Devuelve un
/// mapa por ruta; los archivos ilegibles simplemente se omiten y el escáner
/// usa los datos de MediaStore como respaldo.
Future<Map<String, AudioTagData>> readAudioTagsInBackground(
  List<AudioFileCandidate> files,
) {
  if (files.isEmpty) return Future.value(const {});
  return Isolate.run(() => _readAudioTags(files));
}

Map<String, AudioTagData> _readAudioTags(List<AudioFileCandidate> files) {
  final tags = <String, AudioTagData>{};

  for (final candidate in files) {
    try {
      final metadata = readMetadata(File(candidate.path), getImage: false);
      tags[candidate.path] = AudioTagData(
        title: metadata.title,
        artist: metadata.artist,
        album: metadata.album,
        duration: metadata.duration,
      );
    } catch (_) {
      // Un archivo dañado o con un formato no soportado no debe abortar el
      // escaneo completo.
    }
  }

  return tags;
}
