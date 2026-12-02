import '../../../core/domain/track.dart';

enum DownloadStatus { queued, downloading, paused, completed, failed }

extension DownloadStatusLabel on DownloadStatus {
  String get label => switch (this) {
    DownloadStatus.queued => 'En cola',
    DownloadStatus.downloading => 'Descargando',
    DownloadStatus.paused => 'Pausada',
    DownloadStatus.completed => 'Completada',
    DownloadStatus.failed => 'Fallida',
  };

  bool get isActive =>
      this == DownloadStatus.queued ||
      this == DownloadStatus.downloading ||
      this == DownloadStatus.paused;
}

class DownloadTask {
  const DownloadTask({
    required this.id,
    required this.track,
    required this.status,
    this.progress = 0,
    this.error,
  });

  final String id;
  final Track track;
  final DownloadStatus status;
  final double progress;
  final String? error;

  DownloadTask copyWith({
    DownloadStatus? status,
    double? progress,
    String? error,
    bool clearError = false,
  }) {
    return DownloadTask(
      id: id,
      track: track,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      error: clearError ? null : (error ?? this.error),
    );
  }
}
