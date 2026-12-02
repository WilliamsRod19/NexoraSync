# NexoraSync

Aplicación Android en Flutter para vincular playlists musicales por URL, compararlas con la biblioteca local y descargar las canciones faltantes desde fuentes autorizadas.

## Estado

Proyecto en configuración inicial. El alcance completo está en [`docs/requirements.md`](docs/requirements.md).

## Desarrollo

Requiere Flutter 3.50+, JDK 17 y Android SDK 36.

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

La API key de YouTube se inyectará en tiempo de compilación:

```bash
flutter build apk --debug --dart-define=YOUTUBE_API_KEY=tu_key
```
