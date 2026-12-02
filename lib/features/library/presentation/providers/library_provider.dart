import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/track.dart';
import '../../../../data/mock/mock_data.dart';

final libraryProvider = Provider<List<Track>>((ref) => mockLibraryTracks);
