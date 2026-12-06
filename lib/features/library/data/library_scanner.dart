// Los parámetros públicos con nombre son parte de la API del escáner; los
// campos se mantienen privados.
// ignore_for_file: prefer_initializing_formals

import 'dart:math' as math;

import '../../../core/domain/track.dart';
import '../domain/audio_scan.dart';
import '../domain/library_folder.dart';
import '../domain/library_scan_exception.dart';
import '../domain/local_ids.dart';
import 'audio_file_source.dart';
import 'audio_metadata.dart';
import 'audio_permission.dart';
import 'library_folder_repository.dart';
import 'library_repository.dart';

abstract interface class LibraryScannerContract {
  Future<LibraryScanResult> scan({
    void Function(int processed, int total)? onProgress,
  });
}

class LibraryScanner implements LibraryScannerContract {
  LibraryScanner({
    required AudioFileSource source,
    required LibraryRepository repository,
    required LibraryFolderRepository folderRepository,
    required AudioPermissionGate permissionGate,
    AudioMetadataBatchReader metadataReader = readAudioTagsInBackground,
    int batchSize = 80,
  }) : _source = source,
       _repository = repository,
       _folderRepository = folderRepository,
       _permissionGate = permissionGate,
       _metadataReader = metadataReader,
       _batchSize = batchSize;

  final AudioFileSource _source;
  final LibraryRepository _repository;
  final LibraryFolderRepository _folderRepository;
  final AudioPermissionGate _permissionGate;
  final AudioMetadataBatchReader _metadataReader;
  final int _batchSize;

  @override
  Future<LibraryScanResult> scan({
    void Function(int processed, int total)? onProgress,
  }) async {
    final LibraryFolder? folder = await _folderRepository.read();
    if (folder == null) {
      throw const LibraryFolderNotSelectedException();
    }

    final permission = await _permissionGate.request();
    if (permission != AudioPermissionOutcome.granted) {
      throw LibraryPermissionException(
        permanentlyDenied:
            permission == AudioPermissionOutcome.permanentlyDenied,
      );
    }

    final List<AudioFileCandidate> candidates;
    try {
      candidates = await _source.listAudioFiles(folder);
    } catch (error) {
      throw LibraryScanException(
        'No se pudo leer la carpeta de la biblioteca: $error',
      );
    }

    final uniqueCandidates = <String, AudioFileCandidate>{
      for (final candidate in candidates) candidate.path: candidate,
    }.values.toList();

    final tags = <String, AudioTagData>{};
    if (uniqueCandidates.isNotEmpty) {
      onProgress?.call(0, uniqueCandidates.length);
      for (
        var start = 0;
        start < uniqueCandidates.length;
        start += _batchSize
      ) {
        final end = math.min(start + _batchSize, uniqueCandidates.length);
        try {
          tags.addAll(
            await _metadataReader(uniqueCandidates.sublist(start, end)),
          );
        } catch (_) {
          // Si la lectura de etiquetas falla, seguimos con los datos de
          // MediaStore para no abortar el escaneo.
        }
        onProgress?.call(end, uniqueCandidates.length);
      }
    }

    final scanned = [
      for (final candidate in uniqueCandidates)
        _combine(candidate, tags[candidate.path]),
    ];
    final snapshot = await _repository.replaceLibrarySnapshot(
      scanned,
      folder: folder,
    );
    final duplicates = await _repository.findDuplicateGroups();

    return LibraryScanResult(
      scanned: scanned.length,
      added: snapshot.added,
      updated: snapshot.updated,
      removed: snapshot.removed,
      duplicateGroups: duplicates.length,
      scannedAt: DateTime.now(),
    );
  }

  ScannedAudioTrack _combine(AudioFileCandidate candidate, AudioTagData? tags) {
    final title =
        _firstValue([tags?.title, candidate.title]) ??
        _withoutExtension(candidate.fileName);
    final artist =
        _firstValue([tags?.artist, candidate.artist]) ?? 'Artista desconocido';
    final album =
        _firstValue([tags?.album, candidate.album]) ?? 'Álbum desconocido';
    final duration = tags?.duration ?? candidate.duration ?? Duration.zero;

    return ScannedAudioTrack(
      track: Track(
        id: localTrackIdForPath(candidate.path),
        title: title,
        artist: artist,
        album: album,
        duration: duration.isNegative ? Duration.zero : duration,
      ),
      path: candidate.path,
      fileName: candidate.fileName,
      sizeBytes: candidate.sizeBytes,
    );
  }
}

String? _firstValue(List<String?> values) {
  for (final value in values) {
    final cleaned = _cleanTag(value);
    if (cleaned != null) return cleaned;
  }
  return null;
}

String? _cleanTag(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  if (trimmed.toLowerCase() == '<unknown>') return null;
  return trimmed;
}

String _withoutExtension(String fileName) {
  final dot = fileName.lastIndexOf('.');
  return dot > 0 ? fileName.substring(0, dot) : fileName;
}
