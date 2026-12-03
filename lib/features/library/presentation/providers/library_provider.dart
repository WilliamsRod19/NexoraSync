import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/track.dart';
import '../../data/library_repository.dart';

final libraryProvider = StreamProvider<List<Track>>((ref) {
  return ref.watch(libraryRepositoryProvider).watchLocalTracks();
});
