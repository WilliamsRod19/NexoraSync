import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// Debe sobrescribirse en `main()` o en los tests con una instancia abierta.
final databaseProvider = Provider<AppDatabase>((ref) {
  throw StateError(
    'databaseProvider no inicializado: sobrescribilo con AppDatabase en '
    'ProviderScope(overrides: [...]).',
  );
});
