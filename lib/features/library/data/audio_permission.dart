import 'package:permission_handler/permission_handler.dart';

enum AudioPermissionOutcome { granted, denied, permanentlyDenied }

/// Punto de entrada para pedir acceso a los archivos de audio. Se abstrae para
/// poder inyectar un fake en los tests.
abstract interface class AudioPermissionGate {
  Future<AudioPermissionOutcome> request();
}

class PermissionHandlerAudioPermissionGate implements AudioPermissionGate {
  const PermissionHandlerAudioPermissionGate();

  @override
  Future<AudioPermissionOutcome> request() async {
    // En Android 13+ se usa READ_MEDIA_AUDIO; en versiones anteriores,
    // READ_EXTERNAL_STORAGE. permission_handler ignora el permiso que no
    // corresponde a la versión del sistema.
    final statuses = await [Permission.audio, Permission.storage].request();

    if (statuses.values.any((status) => status.isGranted)) {
      return AudioPermissionOutcome.granted;
    }
    if (statuses.values.any((status) => status.isPermanentlyDenied)) {
      return AudioPermissionOutcome.permanentlyDenied;
    }
    return AudioPermissionOutcome.denied;
  }
}
