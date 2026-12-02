import '../../../core/domain/track.dart';

class SyncResult {
  const SyncResult({
    required this.checkedAt,
    required this.playlistNames,
    required this.existing,
    required this.missing,
  });

  final DateTime checkedAt;
  final List<String> playlistNames;
  final List<Track> existing;
  final List<Track> missing;

  int get total => existing.length + missing.length;

  double get progress => total == 0 ? 0 : existing.length / total;
}
