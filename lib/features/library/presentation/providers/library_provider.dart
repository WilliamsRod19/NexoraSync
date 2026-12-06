import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/track.dart';
import '../../data/library_repository.dart';
import '../../domain/audio_scan.dart';

final libraryProvider = StreamProvider<List<Track>>((ref) {
  return ref.watch(libraryRepositoryProvider).watchLocalTracks();
});

final libraryDuplicatesProvider = StreamProvider<List<DuplicateGroup>>((ref) {
  return ref.watch(libraryRepositoryProvider).watchDuplicateGroups();
});
