import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/app_database.dart';
import '../../../data/database/database_provider.dart';
import '../domain/history_entry.dart';

final historyRepositoryProvider = Provider<HistoryRepository>((ref) {
  return HistoryRepository(ref.watch(databaseProvider));
});

class HistoryRepository {
  HistoryRepository(this._db);

  final AppDatabase _db;

  Stream<List<HistoryEntry>> watchAll() {
    final query = _db.select(_db.syncHistoryEntries)
      ..orderBy([(row) => OrderingTerm.desc(row.timestamp)]);

    return query.watch().map(
      (rows) => [for (final row in rows) _toDomain(row)],
    );
  }

  Future<void> add(HistoryEntry entry) async {
    await _db
        .into(_db.syncHistoryEntries)
        .insert(
          SyncHistoryEntriesCompanion.insert(
            id: entry.id,
            type: entry.type.name,
            title: entry.title,
            subtitle: entry.subtitle,
            status: entry.status.name,
            timestamp: entry.timestamp,
          ),
          mode: InsertMode.insertOrReplace,
        );
  }

  Future<void> clear() async {
    await _db.delete(_db.syncHistoryEntries).go();
  }

  HistoryEntry _toDomain(HistoryRow row) => HistoryEntry(
    id: row.id,
    type: HistoryType.values.firstWhere(
      (type) => type.name == row.type,
      orElse: () => HistoryType.verification,
    ),
    title: row.title,
    subtitle: row.subtitle,
    timestamp: row.timestamp,
    status: HistoryStatus.values.firstWhere(
      (status) => status.name == row.status,
      orElse: () => HistoryStatus.partial,
    ),
  );
}
