import 'package:flutter_test/flutter_test.dart';
import 'package:nexorasync/app.dart';

void main() {
  testWidgets('la app muestra NexoraSync', (tester) async {
    await tester.pumpWidget(const NexoraSyncApp());

    expect(find.text('NexoraSync'), findsOneWidget);
  });
}
