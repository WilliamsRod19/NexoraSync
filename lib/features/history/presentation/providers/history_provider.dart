import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/history_repository.dart';
import '../../domain/history_entry.dart';

final historyProvider =
    StreamNotifierProvider<HistoryNotifier, List<HistoryEntry>>(
      HistoryNotifier.new,
    );

class HistoryNotifier extends StreamNotifier<List<HistoryEntry>> {
  @override
  Stream<List<HistoryEntry>> build() {
    return ref.watch(historyRepositoryProvider).watchAll();
  }

  Future<void> add(HistoryEntry entry) {
    return ref.read(historyRepositoryProvider).add(entry);
  }

  Future<void> clear() {
    return ref.read(historyRepositoryProvider).clear();
  }
}
