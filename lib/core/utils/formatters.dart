String formatDuration(Duration duration) {
  final minutes = duration.inMinutes;
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

String formatRelativeDate(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(date.year, date.month, date.day);
  final difference = today.difference(day).inDays;

  if (difference == 0) return 'hoy';
  if (difference == 1) return 'ayer';
  if (difference < 7) return 'hace $difference días';
  return '${_twoDigits(date.day)}/${_twoDigits(date.month)}/${date.year}';
}

String formatTime(DateTime date) =>
    '${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';

String formatDateLabel(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(date.year, date.month, date.day);
  final difference = today.difference(day).inDays;

  if (difference == 0) return 'Hoy';
  if (difference == 1) return 'Ayer';
  return '${_twoDigits(date.day)}/${_twoDigits(date.month)}/${date.year}';
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');
