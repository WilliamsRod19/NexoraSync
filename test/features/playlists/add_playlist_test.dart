import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexorasync/app.dart';

void main() {
  testWidgets('valida y agrega una playlist por URL', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: NexoraSyncApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Agregar'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'no-es-url');
    await tester.tap(find.text('Vincular playlist'));
    await tester.pumpAndSettle();

    expect(
      find.text('Ingresá una URL válida de YouTube o Spotify.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byType(TextField),
      'https://www.youtube.com/playlist?list=abc',
    );
    await tester.tap(find.text('Vincular playlist'));
    await tester.pumpAndSettle();

    expect(find.text('Playlist de YouTube'), findsOneWidget);
  });
}
