import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexorasync/app.dart';

void main() {
  testWidgets('muestra las cuatro tabs principales', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: NexoraSyncApp()));
    await tester.pumpAndSettle();

    expect(find.text('Playlists'), findsWidgets);
    expect(find.text('Biblioteca'), findsOneWidget);
    expect(find.text('Sincronizar'), findsOneWidget);
    expect(find.text('Descargas'), findsOneWidget);
  });

  testWidgets('navega a la biblioteca', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: NexoraSyncApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Biblioteca'));
    await tester.pumpAndSettle();

    expect(find.text('Biblioteca local'), findsOneWidget);
    expect(find.text('Buscar por título, artista o álbum'), findsOneWidget);
  });
}
