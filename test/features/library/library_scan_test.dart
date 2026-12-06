import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexorasync/core/domain/track.dart';
import 'package:nexorasync/data/database/app_database.dart';
import 'package:nexorasync/features/library/data/audio_file_source.dart';
import 'package:nexorasync/features/library/data/audio_permission.dart';
import 'package:nexorasync/features/library/data/library_folder_repository.dart';
import 'package:nexorasync/features/library/data/library_repository.dart';
import 'package:nexorasync/features/library/data/library_scanner.dart';
import 'package:nexorasync/features/library/domain/audio_scan.dart';
import 'package:nexorasync/features/library/domain/library_folder.dart';
import 'package:nexorasync/features/library/domain/library_scan_exception.dart';

void main() {
  late AppDatabase database;
  late LibraryRepository repository;
  late LibraryFolderRepository folderRepository;
  late Directory tempDir;
  late _FakeAudioFileSource source;
  late _FakePermissionGate permissionGate;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = LibraryRepository(database);
    folderRepository = LibraryFolderRepository(database);
    tempDir = await Directory.systemTemp.createTemp('nexorasync_scan_');
    await folderRepository.save(_folderAt(tempDir.path));
    source = _FakeAudioFileSource();
    permissionGate = _FakePermissionGate(AudioPermissionOutcome.granted);
  });

  tearDown(() async {
    await database.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  LibraryScanner buildScanner(
    Map<String, AudioTagData> tags, {
    AudioPermissionGate? permission,
  }) {
    return LibraryScanner(
      source: source,
      repository: repository,
      folderRepository: folderRepository,
      permissionGate: permission ?? permissionGate,
      batchSize: 2,
      metadataReader: (files) async => {
        for (final file in files)
          if (tags[file.path] != null) file.path: tags[file.path]!,
      },
    );
  }

  AudioFileCandidate candidate(
    String path, {
    String? title,
    String? artist,
    String? album,
    Duration? duration,
    int sizeBytes = 1024,
  }) {
    return AudioFileCandidate(
      path: path,
      fileName: path.split('/').last,
      sizeBytes: sizeBytes,
      title: title,
      artist: artist,
      album: album,
      duration: duration,
    );
  }

  test('registra archivos y prioriza los metadatos del archivo', () async {
    final path = '${tempDir.path}/song.mp3';
    source.files = [
      candidate(
        path,
        title: 'Título de MediaStore',
        artist: 'Artista de MediaStore',
        album: 'Álbum de MediaStore',
        duration: const Duration(seconds: 200),
        sizeBytes: 4096,
      ),
    ];
    final progress = <int>[];
    final scanner = buildScanner({
      path: const AudioTagData(
        title: 'Título del archivo',
        artist: 'Artista del archivo',
        album: 'Álbum del archivo',
        duration: Duration(minutes: 3, seconds: 5),
      ),
    });

    final result = await scanner.scan(
      onProgress: (processed, total) => progress.add(processed),
    );

    expect(result.scanned, 1);
    expect(result.added, 1);
    expect(result.updated, 0);
    expect(result.removed, 0);
    expect(progress, [0, 1]);

    final tracks = await repository.fetchLocalTracks();
    expect(tracks, hasLength(1));
    expect(tracks.single.title, 'Título del archivo');
    expect(tracks.single.artist, 'Artista del archivo');
    expect(tracks.single.album, 'Álbum del archivo');
    expect(tracks.single.duration, const Duration(minutes: 3, seconds: 5));

    final files = await repository.watchLocalFiles().first;
    expect(files, hasLength(1));
    expect(files.single.path, path);
    expect(files.single.sizeBytes, 4096);
  });

  test('usa MediaStore y el nombre del archivo como respaldo', () async {
    final path = '${tempDir.path}/Mi canción.mp3';
    source.files = [
      candidate(
        path,
        artist: '<unknown>',
        album: '',
        duration: const Duration(seconds: 90),
      ),
    ];
    final scanner = buildScanner({});

    await scanner.scan();

    final track = (await repository.fetchLocalTracks()).single;
    expect(track.title, 'Mi canción');
    expect(track.artist, 'Artista desconocido');
    expect(track.album, 'Álbum desconocido');
    expect(track.duration, const Duration(seconds: 90));
  });

  test('un permiso denegado no modifica la biblioteca', () async {
    permissionGate = _FakePermissionGate(AudioPermissionOutcome.denied);
    source.files = [candidate('${tempDir.path}/song.mp3')];
    final scanner = buildScanner({});

    await expectLater(
      scanner.scan(),
      throwsA(
        isA<LibraryPermissionException>().having(
          (error) => error.permanentlyDenied,
          'permanentlyDenied',
          false,
        ),
      ),
    );

    expect(await repository.fetchLocalTracks(), isEmpty);
    expect(source.calls, 0);
  });

  test('informa cuando el permiso quedó bloqueado', () async {
    final scanner = buildScanner(
      {},
      permission: _FakePermissionGate(AudioPermissionOutcome.permanentlyDenied),
    );

    await expectLater(
      scanner.scan(),
      throwsA(
        isA<LibraryPermissionException>().having(
          (error) => error.permanentlyDenied,
          'permanentlyDenied',
          true,
        ),
      ),
    );
  });

  test('actualiza metadatos y elimina archivos que ya no existen', () async {
    final firstPath = '${tempDir.path}/a.mp3';
    final secondPath = '${tempDir.path}/b.mp3';
    await File(firstPath).writeAsString('a');
    await File(secondPath).writeAsString('b');
    source.files = [
      candidate(firstPath, title: 'Viejo título'),
      candidate(secondPath, title: 'Otra canción'),
    ];

    await buildScanner({
      firstPath: const AudioTagData(title: 'Viejo título', artist: 'Artista'),
      secondPath: const AudioTagData(title: 'Otra canción', artist: 'Artista'),
    }).scan();

    await File(secondPath).delete();
    source.files = [candidate(firstPath, title: 'Título nuevo')];
    final result = await buildScanner({
      firstPath: const AudioTagData(title: 'Título nuevo', artist: 'Artista'),
    }).scan();

    expect(result.scanned, 1);
    expect(result.added, 0);
    expect(result.updated, 1);
    expect(result.removed, 1);

    final tracks = await repository.fetchLocalTracks();
    expect(tracks, hasLength(1));
    expect(tracks.single.title, 'Título nuevo');
    expect(await database.select(database.tracks).get(), hasLength(1));
  });

  test('un rescaneo sin cambios no cuenta actualizaciones', () async {
    final path = '${tempDir.path}/a.mp3';
    await File(path).writeAsString('a');
    source.files = [candidate(path)];
    final tags = {
      path: const AudioTagData(title: 'Canción', artist: 'Artista'),
    };

    await buildScanner(tags).scan();
    final result = await buildScanner(tags).scan();

    expect(result.scanned, 1);
    expect(result.added, 0);
    expect(result.updated, 0);
    expect(result.removed, 0);
  });

  test('conserva archivos existentes que MediaStore no reporta', () async {
    final path = '${tempDir.path}/a.mp3';
    await File(path).writeAsString('a');
    source.files = [candidate(path)];

    await buildScanner({}).scan();
    source.files = [];
    final result = await buildScanner({}).scan();

    expect(result.removed, 0);
    expect(await repository.fetchLocalTracks(), hasLength(1));
  });

  test('sin carpeta elegida no escanea', () async {
    await folderRepository.clear();
    source.files = [candidate('${tempDir.path}/song.mp3')];
    final scanner = buildScanner({});

    await expectLater(
      scanner.scan(),
      throwsA(isA<LibraryFolderNotSelectedException>()),
    );

    expect(source.calls, 0);
    expect(await repository.fetchLocalTracks(), isEmpty);
  });

  test('quita registros que quedaron fuera de la carpeta', () async {
    final outsideDir = await Directory.systemTemp.createTemp(
      'nexorasync_outside_',
    );
    final outsidePath = '${outsideDir.path}/whatsapp.ogg';
    await File(outsidePath).writeAsString('audio');

    await repository.registerLocalFile(
      id: 'outside',
      track: const Track(
        id: 'outside-track',
        title: 'Audio de WhatsApp',
        artist: 'WhatsApp',
        album: 'WhatsApp',
        duration: Duration(seconds: 2),
      ),
      path: outsidePath,
      fileName: 'whatsapp.ogg',
      sizeBytes: 5,
    );

    source.files = [];
    final result = await buildScanner({}).scan();

    expect(result.removed, 1);
    expect(await repository.fetchLocalTracks(), isEmpty);
    expect(await database.select(database.tracks).get(), isEmpty);

    await outsideDir.delete(recursive: true);
  });

  test('cambiar de carpeta limpia registros de otras ubicaciones', () async {
    final insidePath = '${tempDir.path}/dentro.mp3';
    source.files = [candidate(insidePath)];
    await buildScanner({
      insidePath: const AudioTagData(title: 'Dentro', artist: 'Artista'),
    }).scan();

    final outsideDir = await Directory.systemTemp.createTemp(
      'nexorasync_outside_',
    );
    final outsidePath = '${outsideDir.path}/fuera.mp3';
    await File(outsidePath).writeAsString('audio');
    await repository.registerLocalFile(
      id: 'outside',
      track: const Track(
        id: 'outside-track',
        title: 'Fuera',
        artist: 'Otro artista',
        album: 'Otro álbum',
        duration: Duration(seconds: 3),
      ),
      path: outsidePath,
      fileName: 'fuera.mp3',
      sizeBytes: 5,
    );

    final newDir = await Directory.systemTemp.createTemp('nexorasync_new_');
    final removed = await repository.pruneOutsideFolder(_folderAt(newDir.path));

    expect(removed, 2);
    expect(await repository.fetchLocalTracks(), isEmpty);

    await outsideDir.delete(recursive: true);
    await newDir.delete(recursive: true);
  });

  test('identifica duplicados por título y artista normalizados', () async {
    final firstPath = '${tempDir.path}/cancion.mp3';
    final secondPath = '${tempDir.path}/cancion-copia.mp3';
    source.files = [candidate(firstPath), candidate(secondPath)];

    final result = await buildScanner({
      firstPath: const AudioTagData(title: 'Canción Ñandú', artist: 'AC/DC'),
      secondPath: const AudioTagData(title: 'cancion nandu', artist: 'ac dc'),
    }).scan();

    final groups = await repository.findDuplicateGroups();
    expect(groups, hasLength(1));
    expect(groups.single.files, hasLength(2));
    expect(result.duplicateGroups, 1);
  });
}

class _FakeAudioFileSource implements AudioFileSource {
  List<AudioFileCandidate> files = const [];
  int calls = 0;
  LibraryFolder? lastFolder;

  @override
  Future<List<AudioFileCandidate>> listAudioFiles(LibraryFolder folder) async {
    calls++;
    lastFolder = folder;
    return files;
  }
}

class _FakePermissionGate implements AudioPermissionGate {
  _FakePermissionGate(this.outcome);

  final AudioPermissionOutcome outcome;

  @override
  Future<AudioPermissionOutcome> request() async => outcome;
}

LibraryFolder _folderAt(String path) {
  return LibraryFolder(
    volume: 'external_primary',
    relativePath: 'Music/NexoraSync/',
    treeUri: 'content://nexorasync/tree',
    displayName: 'NexoraSync',
    path: path,
  );
}
