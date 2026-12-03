import 'package:flutter_test/flutter_test.dart';
import 'package:nexorasync/data/database/app_database.dart';

import 'helpers/test_app.dart';

void main() {
  late AppDatabase database;

  setUp(() async {
    database = await createTestDatabase();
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
  });
}
