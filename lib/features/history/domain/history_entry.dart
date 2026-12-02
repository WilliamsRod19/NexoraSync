enum HistoryType { verification, download }

enum HistoryStatus { success, partial, failed }

class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.timestamp,
    required this.status,
  });

  final String id;
  final HistoryType type;
  final String title;
  final String subtitle;
  final DateTime timestamp;
  final HistoryStatus status;
}
