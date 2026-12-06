/// Carpeta del almacenamiento que NexoraSync usa como biblioteca y destino de
/// descargas. Se guarda en la base local y sobrevive entre escaneos.
class LibraryFolder {
  const LibraryFolder({
    required this.volume,
    required this.relativePath,
    required this.treeUri,
    required this.displayName,
    required this.path,
  });

  /// Nombre del volumen de MediaStore (`external_primary` o el UUID de la SD).
  final String volume;

  /// Ruta relativa dentro del volumen, normalizada con barra final
  /// (por ejemplo, `Music/NexoraSync/`).
  final String relativePath;

  /// URI del árbol SAF con permiso persistente, para futuras descargas.
  final String treeUri;

  /// Nombre visible de la carpeta.
  final String displayName;

  /// Ruta absoluta para mostrar y comparar archivos. Puede quedar vacía si el
  /// sistema no permite resolverla (tarjeta SD en versiones antiguas).
  final String path;

  String get readablePath =>
      path.isNotEmpty ? path : relativePath.replaceAll(RegExp(r'/+$'), '');

  /// Indica si una ruta absoluta pertenece a esta carpeta.
  bool containsPath(String filePath) {
    final normalizedFile = _normalize(filePath);
    if (normalizedFile.isEmpty) return false;

    final root = _normalize(path);
    if (root.isNotEmpty &&
        (normalizedFile == root || normalizedFile.startsWith('$root/'))) {
      return true;
    }

    // Respaldo cuando el sistema no pudo resolver la ruta absoluta: se compara
    // la ruta relativa. Se exige el prefijo `/` para no confundir carpetas con
    // nombres parecidos.
    final relative = relativePath.replaceAll(RegExp(r'/+$'), '');
    if (relative.isEmpty) return false;
    return normalizedFile.contains('/$relative/');
  }

  static String _normalize(String value) {
    return value.replaceAll('\\', '/').replaceAll(RegExp(r'/+$'), '').trim();
  }

  @override
  bool operator ==(Object other) {
    return other is LibraryFolder &&
        other.volume == volume &&
        other.relativePath == relativePath &&
        other.treeUri == treeUri &&
        other.displayName == displayName &&
        other.path == path;
  }

  @override
  int get hashCode =>
      Object.hash(volume, relativePath, treeUri, displayName, path);

  @override
  String toString() => 'LibraryFolder($readablePath)';
}
