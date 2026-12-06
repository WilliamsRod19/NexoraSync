import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexorasync/data/database/app_database.dart';
import 'package:nexorasync/features/library/data/library_folder_repository.dart';
import 'package:nexorasync/features/library/domain/library_folder.dart';

void main() {
  late AppDatabase database;
  late LibraryFolderRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = LibraryFolderRepository(database);
  });

  tearDown(() => database.close());

  const folder = LibraryFolder(
    volume: 'external_primary',
    relativePath: 'Music/NexoraSync/',
    treeUri: 'content://nexorasync/tree',
    displayName: 'NexoraSync',
    path: '/storage/emulated/0/Music/NexoraSync',
  );

  test('guarda y lee la carpeta elegida', () async {
    expect(await repository.read(), isNull);

    await repository.save(folder);

    expect(await repository.read(), folder);
  });

  test('clear quita la carpeta guardada', () async {
    await repository.save(folder);

    await repository.clear();

    expect(await repository.read(), isNull);
  });

  test('containsPath reconoce la carpeta y sus subcarpetas', () {
    expect(
      folder.containsPath('/storage/emulated/0/Music/NexoraSync/a.mp3'),
      isTrue,
    );
    expect(
      folder.containsPath('/storage/emulated/0/Music/NexoraSync/Sub/b.mp3'),
      isTrue,
    );
    expect(
      folder.containsPath('/storage/emulated/0/Music/NexoraSync2/c.mp3'),
      isFalse,
    );
    expect(
      folder.containsPath('/storage/emulated/0/Music/Otra/d.mp3'),
      isFalse,
    );
  });

  test('containsPath usa la ruta relativa si no hay absoluta', () {
    const relativeFolder = LibraryFolder(
      volume: 'external_primary',
      relativePath: 'Music/NexoraSync/',
      treeUri: 'content://nexorasync/tree',
      displayName: 'NexoraSync',
      path: '',
    );

    expect(
      relativeFolder.containsPath('/storage/1234/Music/NexoraSync/a.mp3'),
      isTrue,
    );
    expect(
      relativeFolder.containsPath('/storage/1234/Music/Otra/a.mp3'),
      isFalse,
    );
  });
}
