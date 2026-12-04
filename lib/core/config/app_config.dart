abstract final class AppConfig {
  /// Se inyecta en tiempo de compilación:
  /// `flutter run --dart-define=YOUTUBE_API_KEY=...`
  static const String youtubeApiKey = String.fromEnvironment('YOUTUBE_API_KEY');

  static bool get hasYouTubeApiKey => youtubeApiKey.trim().isNotEmpty;
}
