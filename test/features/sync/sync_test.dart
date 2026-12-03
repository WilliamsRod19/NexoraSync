import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexorasync/data/database/app_database.dart';

import '../../helpers/test_app.dart';

void main() {
  late AppDatabase database;

  setUp(() async {
    database = await createTestDatabase();
  });

  tearDown(() async {
    await database.close();
  });

  testWidgets('verifica y muestra el resumen de sincronización', (
    tester,
  ) async {
    await pumpTestApp(tester, database);

    await tester.tap(find.text('Sincronizar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Verificar seleccionadas'));
    await tester.pumpAndSettle();

    expect(find.text('Existentes'), findsOneWidget);
    expect(find.text('Faltantes'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Descargar faltantes'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Descargar faltantes'));
    await tester.pumpAndSettle();

    expect(find.text('Iniciar descargas'), findsOneWidget);
  });
}
