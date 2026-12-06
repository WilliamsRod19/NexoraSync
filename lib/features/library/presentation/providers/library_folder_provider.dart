import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/library_folder_picker.dart';
import '../../data/library_folder_repository.dart';
import '../../data/library_repository.dart';
import '../../domain/library_folder.dart';

final libraryFolderPickerProvider = Provider<LibraryFolderPicker>((ref) {
  return const MethodChannelLibraryFolderPicker();
});

final libraryFolderProvider =
    AsyncNotifierProvider<LibraryFolderNotifier, LibraryFolder?>(
      LibraryFolderNotifier.new,
    );

class FolderSelectionResult {
  const FolderSelectionResult({
    required this.folder,
    required this.removedFromDatabase,
  });

  final LibraryFolder folder;

  /// Registros quitados de la base porque quedaron fuera de la carpeta nueva.
  /// No representa archivos borrados del dispositivo.
  final int removedFromDatabase;
}

class LibraryFolderNotifier extends AsyncNotifier<LibraryFolder?> {
  @override
  Future<LibraryFolder?> build() {
    return ref.watch(libraryFolderRepositoryProvider).read();
  }

  /// Abre el selector del sistema y guarda la carpeta elegida. Luego quita de
  /// la base los registros que quedaron fuera de la nueva carpeta. Devuelve
  /// `null` si el usuario cancela.
  Future<FolderSelectionResult?> chooseFolder() async {
    final folder = await ref.read(libraryFolderPickerProvider).pickFolder();
    if (folder == null) return null;

    await ref.read(libraryFolderRepositoryProvider).save(folder);
    final removed = await ref
        .read(libraryRepositoryProvider)
        .pruneOutsideFolder(folder);
    state = AsyncData(folder);
    return FolderSelectionResult(folder: folder, removedFromDatabase: removed);
  }

  Future<void> clear() async {
    await ref.read(libraryFolderRepositoryProvider).clear();
    state = const AsyncData(null);
  }
}
