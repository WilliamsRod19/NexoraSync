class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.duration,
  });

  final String id;
  final String title;
  final String artist;
  final String album;
  final Duration duration;

  String get subtitle => '$artist · $album';
}
