import 'package:flutter_test/flutter_test.dart';
import 'package:nexorasync/data/database/app_database.dart';
import 'package:nexorasync/features/library/data/library_folder_repository.dart';
import 'package:nexorasync/features/library/data/library_scanner.dart';
import 'package:nexorasync/features/library/domain/audio_scan.dart';
import 'package:nexorasync/features/library/domain/library_folder.dart';
import 'package:nexorasync/features/library/presentation/providers/library_scan_provider.dart';

import 'helpers/test_app.dart';

void main() {
  late AppDatabase database;

  setUp(() async {
    database = await createTestDatabase();
    await _saveTestFolder(database);
  });

  tearDown(() async {
    await database.close();
  });

  testWidgets('muestra las cuatro tabs principales', (tester) async {
    await pumpTestApp(tester, database);

    expect(find.text('Playlists'), findsWidgets);
    expect(find.text('Biblioteca'), findsOneWidget);
    expect(find.text('Sincronizar'), findsOneWidget);
    expect(find.text('Descargas'), findsOneWidget);
  });

  testWidgets('navega a la biblioteca', (tester) async {
    await pumpTestApp(tester, database);

    await tester.tap(find.text('Biblioteca'));
    await tester.pumpAndSettle();

    expect(find.text('Biblioteca local'), findsOneWidget);
    expect(find.text('Buscar por título, artista o álbum'), findsOneWidget);
    expect(find.text('NexoraSync'), findsWidgets);
  });

  testWidgets('pide elegir carpeta cuando no hay ninguna', (tester) async {
    await LibraryFolderRepository(database).clear();
    await pumpTestApp(tester, database);

    await tester.tap(find.text('Biblioteca'));
    await tester.pumpAndSettle();

    expect(find.text('Elegí una carpeta'), findsOneWidget);
    expect(find.text('Elegir carpeta'), findsOneWidget);
    expect(find.text('Buscar por título, artista o álbum'), findsNothing);
  });

  testWidgets('el reescaneo muestra el resumen del escaneo', (tester) async {
    final scanner = _FakeLibraryScanner(
      LibraryScanResult(
        scanned: 3,
        added: 2,
        updated: 1,
        removed: 0,
        duplicateGroups: 0,
        scannedAt: DateTime(2026, 1, 1),
      ),
    );
    await pumpTestApp(
      tester,
      database,
      overrides: [libraryScannerProvider.overrideWithValue(scanner)],
    );

    await tester.tap(find.text('Biblioteca'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reescanear'));
    await tester.pumpAndSettle();

    expect(
      find.text('3 canciones escaneadas · 2 nuevas · 1 actualizada'),
      findsOneWidget,
    );
  });
}

class _FakeLibraryScanner implements LibraryScannerContract {
  _FakeLibraryScanner(this.result);

  final LibraryScanResult result;

  @override
  Future<LibraryScanResult> scan({
    void Function(int processed, int total)? onProgress,
  }) async {
    onProgress?.call(3, 3);
    return result;
  }
}

Future<void> _saveTestFolder(AppDatabase database) {
  return LibraryFolderRepository(database).save(
    const LibraryFolder(
      volume: 'external_primary',
      relativePath: 'Music/NexoraSync/',
      treeUri: 'content://nexorasync/tree',
      displayName: 'NexoraSync',
      path: '/storage/emulated/0/Music/NexoraSync',
    ),
  );
}
