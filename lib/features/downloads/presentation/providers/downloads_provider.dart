import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/track.dart';
import '../../../../data/mock/mock_data.dart';
import '../../../history/domain/history_entry.dart';
import '../../../history/presentation/providers/history_provider.dart';
import '../../domain/download_task.dart';

final downloadsProvider =
    NotifierProvider<DownloadsNotifier, List<DownloadTask>>(
      DownloadsNotifier.new,
    );

class DownloadsNotifier extends Notifier<List<DownloadTask>> {
  @override
  List<DownloadTask> build() => buildMockDownloads();

  void enqueue(List<Track> tracks) {
    if (tracks.isEmpty) return;

    final now = DateTime.now();
    final newTasks = [
      for (final track in tracks)
        DownloadTask(
          id: 'd-${now.microsecondsSinceEpoch}-${track.id}',
          track: track,
          status: DownloadStatus.queued,
        ),
    ];

    state = [...state, ...newTasks];
    unawaited(
      ref
          .read(historyProvider.notifier)
          .add(
            HistoryEntry(
              id: 'h-${now.microsecondsSinceEpoch}',
              type: HistoryType.download,
              title: 'Descargas en cola',
              subtitle: '${newTasks.length} canciones agregadas',
              timestamp: now,
              status: HistoryStatus.partial,
            ),
          ),
    );
  }

  void togglePause(String id) {
    state = [
      for (final task in state)
        if (task.id == id)
          switch (task.status) {
            DownloadStatus.downloading => task.copyWith(
              status: DownloadStatus.paused,
            ),
            DownloadStatus.paused => task.copyWith(
              status: DownloadStatus.downloading,
            ),
            _ => task,
          }
        else
          task,
    ];
  }

  void retry(String id) {
    state = [
      for (final task in state)
        if (task.id == id)
          task.copyWith(
            status: DownloadStatus.queued,
            progress: 0,
            clearError: true,
          )
        else
          task,
    ];
  }

  void cancel(String id) {
    state = [
      for (final task in state)
        if (task.id == id)
          task.copyWith(
            status: DownloadStatus.failed,
            error: 'Cancelada por el usuario',
          )
        else
          task,
    ];
  }
}
