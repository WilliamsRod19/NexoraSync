import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../data/playlist_import_service.dart';
import '../../data/playlist_repository.dart';
import '../../data/youtube/youtube_api.dart';

final youtubePlaylistSourceProvider = Provider<YouTubePlaylistSource>((ref) {
  return YouTubeApiClient(AppConfig.youtubeApiKey);
});

final playlistImportServiceProvider = Provider<PlaylistImportService>((ref) {
  return PlaylistImportService(
    ref.watch(youtubePlaylistSourceProvider),
    ref.watch(playlistRepositoryProvider),
  );
});
