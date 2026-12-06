class LibraryPermissionException implements Exception {
  const LibraryPermissionException({required this.permanentlyDenied});

  final bool permanentlyDenied;

  String get message => permanentlyDenied
      ? 'El permiso de audio está bloqueado. Habilitalo desde los ajustes '
            'del sistema para escanear la biblioteca.'
      : 'NexoraSync necesita permiso para leer los archivos de audio del '
            'dispositivo.';

  @override
  String toString() => message;
}

class LibraryScanException implements Exception {
  const LibraryScanException(this.message);

  final String message;

  @override
  String toString() => message;
}

class LibraryFolderNotSelectedException extends LibraryScanException {
  const LibraryFolderNotSelectedException()
    : super(
        'Elegí una carpeta para la biblioteca antes de escanear. Así '
        'NexoraSync solo lee los audios de esa carpeta.',
      );
}

class LibraryFolderException implements Exception {
  const LibraryFolderException(this.message);

  final String message;

  @override
  String toString() => message;
}
