# AGENTS.md

## Estado y stack
- App Android en Flutter (solo Android). Flutter 3.50.1 / Dart 3.14.0, JDK 17 Temurin y Android SDK 37.
- `docs/requirements.md` es la fuente de verdad del alcance (Partes 1–8). Léelo antes de implementar y mantenlo en español.
- Producto y directorio: **NexoraSync**. Paquete Dart: `nexorasync`. applicationId: `com.nexorasync`.

## Entorno
- El shell del usuario es **fish**. `~/.config/fish/config.fish` ya exporta `JAVA_HOME`, `ANDROID_HOME`, `ANDROID_SDK_ROOT` y el `PATH`.
- Desde bash (herramientas de agentes) usá `fish -lc 'flutter ...'` o exportá antes de ejecutar:

```bash
export JAVA_HOME="$HOME/.local/opt/temurin-17"
export ANDROID_HOME="$HOME/Android/Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="$JAVA_HOME/bin:$HOME/development/flutter/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"
```

## Comandos
- `flutter analyze`
- `flutter test`
- `flutter test test/widget_test.dart` (un solo archivo)
- Tests de features en `test/features/<feature>/`
- `flutter build apk --debug` (verificado; genera `build/app/outputs/flutter-apk/app-debug.apk`)
- Importación real de YouTube: agregar `--dart-define=YOUTUBE_API_KEY=...` a `flutter run` o `flutter build apk`
- `flutter build apk --release` (firma con la debug key; configurar signing antes de distribuir)
- Codegen de Drift: `dart run build_runner build` (en build_runner 2.17 la opción `--delete-conflicting-outputs` ya no existe y se ignora)

## Quirks verificados
- La plantilla de Flutter 3.50 importa `package:material_ui/material_ui.dart`, **no** `package:flutter/material.dart`. Seguí esa convención.
- `android/app/build.gradle.kts` usa `compileSdk = 37` a propósito: `flutter_local_notifications` y `permission_handler_android` lo exigen. No volver a `flutter.compileSdkVersion` (36).
- `sqlite3_flutter_libs` está EOL y no hace nada desde `0.6.0`; `sqlite3` 3.x ya incluye las librerías nativas. No lo vuelvas a agregar.
- `minSdk = 26` y desugaring habilitado (requisito de `flutter_local_notifications`).
- `android/gradle.properties` usa `android.builtInKotlin=true`: todos los plugins compilan con Built-in Kotlin de AGP 9. El warning de KGP de `workmanager_android` **sigue apareciendo** porque Flutter lo detecta de forma estática leyendo el `apply plugin: 'kotlin-android'` del plugin (issue #747), aunque con el flag en `true` ese `apply` no se ejecuta. No bloquea el build; revertir el flag no quita el warning y sí vuelve a usar KGP en runtime.
- API key de YouTube: `--dart-define=YOUTUBE_API_KEY=...`. Nunca commitearla.
- Selector de carpeta: se acepta solo el proveedor `com.android.externalstorage.documents` (almacenamiento interno/SD); otros proveedores no se pueden mapear a MediaStore y se rechazan con un mensaje. El filtro `RELATIVE_PATH LIKE ? ESCAPE '\' + VOLUME_NAME` se verificó en un Xiaomi Android 14 con `adb shell content query`.

## Estado de implementación
- Parte 1 (proyecto y toolchain): completa.
- Parte 2 (UI y navegación): completa.
- Parte 3 (base de datos local con Drift): completa. Playlists, catálogo de canciones, archivos locales e historial persisten en SQLite.
- Parte 4 (gestión de playlists + YouTube): completa. Importación por URL con YouTube Data API v3, guardado de canciones y actualización de playlists. Spotify se detecta pero todavía no se importa. Sin descargas reales.
- Parte 5 (biblioteca musical): completa. Carpeta elegida con el selector SAF del sistema, escaneo acotado vía MediaStore, permisos de audio, lectura de etiquetas con `audio_metadata_reader`, registro en Drift, limpieza automática de registros fuera de la carpeta o de archivos inexistentes e identificación de duplicados. La limpieza afecta solo a la base local: nunca borra archivos del dispositivo y los mensajes lo aclaran.
- Los datos de demostración de `lib/data/mock/mock_data.dart` se siembran en la base solo en debug (`seedDemoDataIfEmpty`) cuando está vacía. Sus URLs son ficticias: actualizarlas contra YouTube devuelve "No se encontró la playlist".

## Estructura
- `lib/core/`: constantes, errores, tema (`theme/app_theme.dart`), utilidades y widgets compartidos.
- `lib/core/config/app_config.dart`: flags de compilación (`YOUTUBE_API_KEY`).
- `lib/core/domain/`: entidades transversales (`Track`).
- `lib/data/database/`: esquema Drift (`app_database.dart` + `.g.dart`), `database_provider.dart`, `mappers.dart` y `seed/demo_seed.dart`.
- `lib/data/mock/`: datos de demostración.
- `lib/features/<feature>/{data,domain,presentation}/` para `playlists`, `library`, `sync`, `downloads`, `history` y `settings`.
- `lib/features/playlists/data/youtube/`: cliente de YouTube (`YouTubeApiClient`) y modelos de importación.
- `lib/features/library/data/`: `library_scanner.dart` (orquesta carpeta + permiso + escaneo + persistencia), `audio_file_source.dart` (MediaStore por MethodChannel), `audio_metadata.dart` (etiquetas en isolate), `audio_permission.dart`, `library_folder_picker.dart` (selector SAF), `library_folder_repository.dart` (persistencia de la carpeta) y `library_repository.dart`.
- `lib/features/library/domain/`: modelos del escaneo (`audio_scan.dart`), carpeta de la biblioteca (`library_folder.dart`), excepción de permisos/escaneo e IDs estables derivados de la ruta (`local_ids.dart`).
- `lib/features/library/presentation/providers/`: `library_provider.dart`, `library_scan_provider.dart` y `library_folder_provider.dart` (carpeta activa y cambio de carpeta).
- `lib/core/utils/track_matching.dart`: normalización de título/artista para duplicados y comparaciones.
- `lib/features/shell/presentation/home_shell.dart`: `NavigationBar` + `IndexedStack` con las cuatro tabs.

## Base de datos
- Tablas: `playlists`, `tracks`, `playlist_tracks` (posición explícita), `local_files`, `sync_history_entries` y `app_settings` (clave/valor; guarda la carpeta de la biblioteca).
- `schemaVersion = 2`; `foreign_keys = ON` en `beforeOpen`. La migración `1 → 2` crea `app_settings`. Al cambiar el esquema, subir la versión y agregar migración.
- Archivo: `<applicationSupportDirectory>/nexorasync.sqlite` vía `NativeDatabase.createInBackground`.
- `databaseProvider` lanza si no se sobrescribe: `main()` crea `AppDatabase` y lo inyecta con `overrideWithValue`; los tests hacen lo mismo con una DB en memoria.
- En widget tests usar `createTestDatabase()` de `test/helpers/test_app.dart` (usa `DatabaseConnection(..., closeStreamsSynchronously: true)` para no dejar timers de Drift pendientes).
- Los providers de playlists, biblioteca e historial son streams de Drift (`StreamNotifierProvider` / `StreamProvider`) y la UI maneja `AsyncValue` con `.when`.

## Integración con YouTube
- `YouTubeApiClient` usa `playlists.list`, `playlistItems.list` (50 por página, tope de 40 páginas) y `videos.list` en lotes de 50 para las duraciones.
- El ID sale del parámetro `?list=`; sirven `youtube.com`, `music.youtube.com`, `youtu.be` y URLs `watch`.
- Artista = canal (`videoOwnerChannelTitle`, sin el sufijo "- Topic"); álbum = título de la playlist; se limpian etiquetas tipo "(Official Video)".
- Errores de API key, cuota, red y playlist inexistente se traducen a mensajes en español (`PlaylistImportException`).
- Spotify se detecta pero se rechaza con un mensaje: sin backend no se puede usar su API.
- En tests, sobrescribir `youtubePlaylistSourceProvider` con un fake (ver `test/features/playlists/add_playlist_test.dart`).

## Biblioteca local
- Permisos: `READ_MEDIA_AUDIO` (Android 13+) y `READ_EXTERNAL_STORAGE` con `maxSdkVersion=32`. Se piden con `Permission.audio` y `Permission.storage`; si el usuario bloquea el permiso, la UI ofrece abrir los ajustes.
- Carpeta: se elige con el selector SAF del sistema (`ACTION_OPEN_DOCUMENT_TREE`) desde el `MethodChannel` `nexorasync/library_folder`. Se guarda volumen de MediaStore, ruta relativa, URI con permiso persistente, nombre visible y ruta absoluta en `app_settings`. Se rechaza la raíz del almacenamiento y los proveedores que no sean almacenamiento interno/SD. Sin carpeta, el escaneo está deshabilitado.
- El listado de archivos lo hace `MainActivity.kt` con un `MethodChannel` (`nexorasync/audio_library`) que consulta MediaStore en un hilo aparte y filtra por `RELATIVE_PATH` + `VOLUME_NAME` en Android 10+ (por `DATA` en Android 8–9). Devuelve ruta, nombre, título/artista/álbum/duración de MediaStore y tamaño. Así los audios de WhatsApp y otras apps quedan fuera.
- Las etiquetas del archivo se leen con `audio_metadata_reader` dentro de `Isolate.run` por lotes de 80; si fallan, se usan los datos de MediaStore y el nombre del archivo como respaldo.
- `LibraryRepository.replaceLibrarySnapshot(scanned, folder:)` hace upsert de canciones y `local_files` por ruta. Quita de la base los registros fuera de la carpeta o cuyo archivo ya no existe; conserva los archivos propios todavía no indexados si siguen existiendo dentro de la carpeta. Después limpia canciones huérfanas. `pruneOutsideFolder` hace la limpieza al cambiar de carpeta.
- **Nunca se borran archivos físicos.** El resumen del escaneo y el aviso de cambio de carpeta dicen explícitamente "registros quitados de la biblioteca (base de datos)" y aclaran que no se borró nada del dispositivo.
- Los IDs de biblioteca se derivan de la ruta con SHA-256 (`local_ids.dart`), por lo que sobreviven entre escaneos.
- Duplicados: grupos con mismo título y artista normalizados (`track_matching.dart`). La UI los muestra como "Posibles duplicados" con los archivos de cada grupo.
- Tests: `test/features/library/` cubre permisos, carpeta/persistencia, metadatos, respaldo, actualización, eliminación, registros fuera de la carpeta, archivos no indexados y duplicados. Para el widget test, sobrescribir `libraryScannerProvider`; si se necesita carpeta, guardarla con `LibraryFolderRepository` antes de montar la app.

## Navegación y tema
- Tabs: Playlists, Biblioteca, Sincronizar y Descargas. Historial y Ajustes se abren desde el AppBar.
- Tema minimalista: fondo `#F7F7F5`, superficies blancas, acento teal `#0F766E`, elevación 0 y bordes de 1 px.
- `ThemeMode.system` por defecto; el modo se cambia desde Ajustes (`themeModeProvider`).
- UI en español, sin excepciones.

## Flujo de trabajo
- **Nunca hacer `git push`.** Los commits se dejan en local; el usuario revisa el funcionamiento y pushea.
- Se puede hacer `git add` y `git commit` cuando el trabajo está verificado.

## Restricciones
- Sin backend, nube, Firebase, Supabase, cuentas de usuario ni servicios de pago/recurrentes.
- Todos los datos en el dispositivo (SQLite/Drift); biblioteca e historial deben funcionar offline.
- Las descargas solo pueden venir de fuentes autorizadas. Nada de scrapers ni extractores de streams.
