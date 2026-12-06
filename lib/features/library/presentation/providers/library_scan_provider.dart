import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/audio_file_source.dart';
import '../../data/audio_permission.dart';
import '../../data/library_folder_repository.dart';
import '../../data/library_repository.dart';
import '../../data/library_scanner.dart';
import '../../domain/audio_scan.dart';
import '../../domain/library_scan_exception.dart';

final audioFileSourceProvider = Provider<AudioFileSource>((ref) {
  return const MediaStoreAudioFileSource();
});

final audioPermissionGateProvider = Provider<AudioPermissionGate>((ref) {
  return const PermissionHandlerAudioPermissionGate();
});

final libraryScannerProvider = Provider<LibraryScannerContract>((ref) {
  return LibraryScanner(
    source: ref.watch(audioFileSourceProvider),
    repository: ref.watch(libraryRepositoryProvider),
    folderRepository: ref.watch(libraryFolderRepositoryProvider),
    permissionGate: ref.watch(audioPermissionGateProvider),
  );
});

final libraryScanProvider =
    NotifierProvider<LibraryScanNotifier, LibraryScanState>(
      LibraryScanNotifier.new,
    );

sealed class LibraryScanState {
  const LibraryScanState();
}

final class LibraryScanIdle extends LibraryScanState {
  const LibraryScanIdle();
}

final class LibraryScanRunning extends LibraryScanState {
  const LibraryScanRunning({this.processed = 0, this.total = 0});

  final int processed;
  final int total;

  double? get progress => total > 0 ? processed / total : null;
}

final class LibraryScanSuccess extends LibraryScanState {
  const LibraryScanSuccess(this.result);

  final LibraryScanResult result;
}

final class LibraryScanPermissionDenied extends LibraryScanState {
  const LibraryScanPermissionDenied({required this.permanentlyDenied});

  final bool permanentlyDenied;
}

final class LibraryScanFailure extends LibraryScanState {
  const LibraryScanFailure(this.message);

  final String message;
}

class LibraryScanNotifier extends Notifier<LibraryScanState> {
  @override
  LibraryScanState build() => const LibraryScanIdle();

  Future<void> scan() async {
    if (state is LibraryScanRunning) return;

    state = const LibraryScanRunning();
    try {
      final result = await ref
          .read(libraryScannerProvider)
          .scan(
            onProgress: (processed, total) {
              if (state is LibraryScanRunning) {
                state = LibraryScanRunning(processed: processed, total: total);
              }
            },
          );
      state = LibraryScanSuccess(result);
    } on LibraryPermissionException catch (error) {
      state = LibraryScanPermissionDenied(
        permanentlyDenied: error.permanentlyDenied,
      );
    } on LibraryScanException catch (error) {
      state = LibraryScanFailure(error.message);
    } catch (error) {
      state = LibraryScanFailure('No se pudo escanear la biblioteca: $error');
    }
  }

  void reset() {
    if (state is! LibraryScanRunning) {
      state = const LibraryScanIdle();
    }
  }
}
