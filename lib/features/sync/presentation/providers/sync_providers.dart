import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/track.dart';
import '../../../history/domain/history_entry.dart';
import '../../../history/presentation/providers/history_provider.dart';
import '../../../library/presentation/providers/library_provider.dart';
import '../../../playlists/presentation/providers/playlists_provider.dart';
import '../../domain/sync_result.dart';

final syncSelectionProvider =
    NotifierProvider<SyncSelectionNotifier, Set<String>>(
      SyncSelectionNotifier.new,
    );

final syncResultProvider = NotifierProvider<SyncResultNotifier, SyncResult?>(
  SyncResultNotifier.new,
);

class SyncSelectionNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final playlists = ref.watch(playlistsProvider).value ?? [];
    return playlists.map((playlist) => playlist.id).toSet();
  }

  void toggle(String id) {
    final next = {...state};
    if (!next.add(id)) {
      next.remove(id);
    }
    state = next;
    ref.read(syncResultProvider.notifier).clear();
  }
}

class SyncResultNotifier extends Notifier<SyncResult?> {
  @override
  SyncResult? build() => null;

  void clear() => state = null;

  void verify() {
    final selectedIds = ref.read(syncSelectionProvider);
    final playlists = (ref.read(playlistsProvider).value ?? [])
        .where((playlist) => selectedIds.contains(playlist.id))
        .toList();
    final libraryKeys = {
      for (final track in ref.read(libraryProvider).value ?? <Track>[])
        _keyOf(track),
    };

    final existing = <Track>[];
    final missing = <Track>[];
    final seen = <String>{};

    for (final playlist in playlists) {
      for (final track in playlist.tracks) {
        final key = _keyOf(track);
        if (!seen.add(key)) continue;
        if (libraryKeys.contains(key)) {
          existing.add(track);
        } else {
          missing.add(track);
        }
      }
    }

    final checkedAt = DateTime.now();
    state = SyncResult(
      checkedAt: checkedAt,
      playlistNames: playlists.map((playlist) => playlist.name).toList(),
      existing: existing,
      missing: missing,
    );

    unawaited(
      ref
          .read(historyProvider.notifier)
          .add(
            HistoryEntry(
              id: 'h-${checkedAt.microsecondsSinceEpoch}',
              type: HistoryType.verification,
              title: 'Verificación completada',
              subtitle:
                  '${playlists.length} playlists · ${missing.length} canciones faltantes',
              timestamp: checkedAt,
              status: missing.isEmpty
                  ? HistoryStatus.success
                  : HistoryStatus.partial,
            ),
          ),
    );
  }

  static String _keyOf(Track track) =>
      '${track.title}|${track.artist}'.toLowerCase();
}
