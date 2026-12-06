import 'package:flutter/services.dart';

import '../domain/library_folder.dart';
import '../domain/library_scan_exception.dart';

/// Abre el selector de carpetas del sistema (SAF) y devuelve la carpeta
/// elegida con permiso persistente. Se abstrae para poder inyectar un fake en
/// los tests.
abstract interface class LibraryFolderPicker {
  Future<LibraryFolder?> pickFolder();
}

class MethodChannelLibraryFolderPicker implements LibraryFolderPicker {
  const MethodChannelLibraryFolderPicker();

  static const _channel = MethodChannel('nexorasync/library_folder');

  @override
  Future<LibraryFolder?> pickFolder() async {
    try {
      final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
        'pickFolder',
      );
      if (raw == null) return null;

      final map = Map<Object?, Object?>.from(raw);
      final volume = (map['volume'] as String?)?.trim();
      final relativePath = (map['relativePath'] as String?)?.trim();
      final treeUri = (map['treeUri'] as String?)?.trim();
      if (volume == null ||
          volume.isEmpty ||
          relativePath == null ||
          relativePath.isEmpty ||
          treeUri == null ||
          treeUri.isEmpty) {
        throw const LibraryFolderException(
          'La carpeta elegida no es válida. Probá con otra carpeta del '
          'almacenamiento interno o de la tarjeta SD.',
        );
      }

      final displayName = (map['displayName'] as String?)?.trim();
      return LibraryFolder(
        volume: volume,
        relativePath: relativePath,
        treeUri: treeUri,
        displayName: displayName == null || displayName.isEmpty
            ? 'Carpeta'
            : displayName,
        path: (map['path'] as String?)?.trim() ?? '',
      );
    } on PlatformException catch (error) {
      throw LibraryFolderException(_messageFor(error));
    } on MissingPluginException {
      throw const LibraryFolderException(
        'El selector de carpetas no está disponible en esta versión de '
        'Android.',
      );
    }
  }

  String _messageFor(PlatformException error) {
    return switch (error.code) {
      'root_not_allowed' =>
        'Elegí una carpeta dentro del almacenamiento, no la raíz.',
      'unsupported_provider' =>
        'Elegí una carpeta desde Almacenamiento interno o desde la tarjeta '
            'SD.',
      'picker_busy' => 'Ya hay un selector de carpetas abierto.',
      _ =>
        error.message?.trim().isNotEmpty == true
            ? error.message!.trim()
            : 'No se pudo abrir el selector de carpetas.',
    };
  }
}
