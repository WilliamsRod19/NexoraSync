import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexorasync/app.dart';
import 'package:nexorasync/data/database/app_database.dart';
import 'package:nexorasync/data/database/database_provider.dart';
import 'package:nexorasync/data/database/seed/demo_seed.dart';

/// Base de datos en memoria con cierre de streams síncrono, para que los
/// widgets tests no dejen timers pendientes al desmontar el árbol.
Future<AppDatabase> createTestDatabase({bool seed = true}) async {
  final database = AppDatabase.forTesting(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
  if (seed) {
    await seedDemoData(database);
  }
  return database;
}

Future<void> pumpTestApp(WidgetTester tester, AppDatabase database) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [databaseProvider.overrideWithValue(database)],
      child: const NexoraSyncApp(),
    ),
  );
  await tester.pumpAndSettle();
}
