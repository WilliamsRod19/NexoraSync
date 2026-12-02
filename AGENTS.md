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
- `flutter build apk --release` (firma con la debug key; configurar signing antes de distribuir)
- Codegen de Drift: `dart run build_runner build --delete-conflicting-outputs`

## Quirks verificados
- La plantilla de Flutter 3.50 importa `package:material_ui/material_ui.dart`, **no** `package:flutter/material.dart`. Seguí esa convención.
- `android/app/build.gradle.kts` usa `compileSdk = 37` a propósito: `flutter_local_notifications` y `permission_handler_android` lo exigen. No volver a `flutter.compileSdkVersion` (36).
- `sqlite3_flutter_libs` está EOL y no hace nada desde `0.6.0`; `sqlite3` 3.x ya incluye las librerías nativas. No lo vuelvas a agregar.
- `minSdk = 26` y desugaring habilitado (requisito de `flutter_local_notifications`).
- `workmanager_android` todavía aplica KGP y emite un warning; hoy no bloquea el build.
- API key de YouTube: `--dart-define=YOUTUBE_API_KEY=...`. Nunca commitearla.

## Estado de implementación
- Parte 1 (proyecto y toolchain): completa.
- Parte 2 (UI y navegación con datos mock): completa. Sin Drift, API de YouTube ni descargas reales todavía.
- Datos mock centralizados en `lib/data/mock/mock_data.dart`; estado en providers de Riverpod.

## Estructura
- `lib/core/`: constantes, errores, tema (`theme/app_theme.dart`), utilidades y widgets compartidos.
- `lib/core/domain/`: entidades transversales (`Track`).
- `lib/data/`: base de datos Drift, modelos, repositorios y `mock/` para datos de la Parte 2.
- `lib/features/<feature>/{data,domain,presentation}/` para `playlists`, `library`, `sync`, `downloads`, `history` y `settings`.
- `lib/features/shell/presentation/home_shell.dart`: `NavigationBar` + `IndexedStack` con las cuatro tabs.

## Navegación y tema
- Tabs: Playlists, Biblioteca, Sincronizar y Descargas. Historial y Ajustes se abren desde el AppBar.
- Tema minimalista: fondo `#F7F7F5`, superficies blancas, acento teal `#0F766E`, elevación 0 y bordes de 1 px.
- `ThemeMode.system` por defecto; el modo se cambia desde Ajustes (`themeModeProvider`).
- UI en español, sin excepciones.

## Restricciones
- Sin backend, nube, Firebase, Supabase, cuentas de usuario ni servicios de pago/recurrentes.
- Todos los datos en el dispositivo (SQLite/Drift); biblioteca e historial deben funcionar offline.
- Las descargas solo pueden venir de fuentes autorizadas. Nada de scrapers ni extractores de streams.
