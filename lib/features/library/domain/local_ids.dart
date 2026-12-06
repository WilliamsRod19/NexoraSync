import 'dart:convert';

import 'package:crypto/crypto.dart';

/// ID estable para una canción descubierta en el dispositivo. Se deriva de la
/// ruta para que un mismo archivo conserve su identidad entre escaneos.
String localTrackIdForPath(String path) => 'local-${_pathHash(path)}';

/// ID estable para la fila de `local_files`.
String localFileIdForPath(String path) => 'file-${_pathHash(path)}';

String _pathHash(String path) =>
    sha256.convert(utf8.encode(path)).toString().substring(0, 24);
