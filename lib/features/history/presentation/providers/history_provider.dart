import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/mock/mock_data.dart';
import '../../domain/history_entry.dart';

final historyProvider = NotifierProvider<HistoryNotifier, List<HistoryEntry>>(
  HistoryNotifier.new,
);

class HistoryNotifier extends Notifier<List<HistoryEntry>> {
  @override
  List<HistoryEntry> build() => buildMockHistory();

  void add(HistoryEntry entry) {
    state = [entry, ...state];
  }
}
