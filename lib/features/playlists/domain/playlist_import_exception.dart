class PlaylistImportException implements Exception {
  const PlaylistImportException(this.message);

  final String message;

  @override
  String toString() => message;
}
