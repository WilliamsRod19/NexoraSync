import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexorasync/app.dart';

void main() {
  testWidgets('verifica y muestra el resumen de sincronización', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: NexoraSyncApp()));
    await tester.pumpAndSettle();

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
