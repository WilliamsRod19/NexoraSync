# NexoraSync — Documento de requisitos

## 1. Descripción del proyecto

NexoraSync es una aplicación móvil para Android que permite vincular una o varias playlists musicales mediante sus URL, consultar sus canciones y compararlas con la biblioteca musical almacenada en el dispositivo.

Su objetivo es identificar las canciones que todavía no están descargadas y permitir al usuario obtenerlas desde fuentes autorizadas.

La aplicación será de uso personal, sin necesidad de crear cuentas ni iniciar sesión en las plataformas musicales.

## 2. Tecnologías

| Tecnología | Uso |
|---|---|
| Flutter | Desarrollo de la aplicación móvil |
| Dart | Lenguaje de programación |
| Riverpod | Gestión de estado |
| Dio | Consultas HTTP y consumo de APIs |
| SQLite + Drift | Base de datos local |
| Path Provider | Acceso a directorios del dispositivo |
| Permission Handler | Gestión de permisos |
| Audio Metadata Reader | Lectura de metadatos de archivos musicales |
| Workmanager | Ejecución de tareas en segundo plano |
| Flutter Local Notifications | Notificaciones locales |
| Android SDK + Gradle | Compilación del APK |

### Herramientas de desarrollo

- Visual Studio Code.
- Flutter SDK.
- Android SDK.
- Git (control de versiones).

**Restricciones tecnológicas:**
- No utilizar backend.
- No utilizar servicios en la nube.
- No utilizar Firebase ni Supabase.
- No utilizar Expo EAS.
- No depender de suscripciones o servicios de pago.
- Generar e instalar el APK localmente.

## 3. Módulos de la aplicación

### 3.1. Gestión de playlists
- Agregar playlists mediante URL.
- Identificar automáticamente la plataforma.
- Registrar múltiples playlists.
- Consultar información de las playlists.
- Eliminar playlists vinculadas.
- Actualizar la información de las playlists.

### 3.2. Integración con plataformas
- Integración con YouTube Data API v3 mediante API Key, sin iniciar sesión.
- Compatibilidad con playlists públicas y no listadas accesibles mediante URL.
- Integración opcional con Spotify, sujeta a las restricciones de su API.
- Obtener títulos, artistas, álbumes y duración de las canciones.

### 3.3. Biblioteca musical local
- Escanear los archivos musicales del dispositivo.
- Registrar canciones encontradas.
- Leer metadatos de los archivos.
- Identificar canciones duplicadas.
- Mantener actualizado el registro de archivos locales.

### 3.4. Sistema de sincronización
- Verificar manualmente las playlists.
- Comparar las canciones de las playlists con la biblioteca local.
- Identificar canciones existentes y faltantes.
- Mostrar la cantidad de canciones pendientes.
- Solicitar confirmación antes de iniciar las descargas.
- Evitar procesar canciones que ya existen localmente.

### 3.5. Sistema de descargas
- Obtener canciones desde fuentes autorizadas.
- Descargar múltiples canciones.
- Mostrar el progreso de cada descarga.
- Gestionar errores y reintentos.
- Permitir cancelar descargas.
- Guardar los archivos en el dispositivo.
- Actualizar la biblioteca después de cada descarga.

### 3.6. Historial y configuración
- Consultar verificaciones anteriores.
- Consultar descargas completadas y fallidas.
- Configurar la ubicación de almacenamiento.
- Consultar información de la biblioteca musical.

## 4. Proceso de desarrollo

### Part 1 — Configuración inicial
- Instalar y configurar Flutter.
- Crear el proyecto.
- Configurar las dependencias iniciales.
- Establecer la estructura de carpetas.
- Configurar el proyecto para Android.
- Realizar una primera compilación APK.

### Part 2 — Diseño de la aplicación
- Diseñar la interfaz principal.
- Crear la navegación.
- Diseñar las pantallas de playlists.
- Diseñar la pantalla de biblioteca.
- Diseñar la pantalla de sincronización.
- Diseñar la pantalla de descargas.

### Part 3 — Base de datos local
- Configurar SQLite con Drift.
- Implementar el almacenamiento de playlists.
- Implementar el almacenamiento de canciones.
- Implementar el registro de archivos locales.
- Implementar el historial de sincronización.

### Part 4 — Gestión de playlists
- Implementar el registro de playlists mediante URL.
- Identificar la plataforma de origen.
- Implementar la integración con YouTube.
- Consultar y almacenar las canciones.
- Implementar la actualización de playlists.

### Part 5 — Biblioteca musical
- Implementar los permisos de almacenamiento.
- Elegir una carpeta de la biblioteca con el selector del sistema.
- Escanear solamente los archivos musicales de esa carpeta.
- Leer sus metadatos.
- Registrar las canciones encontradas.
- Identificar duplicados.
- Quitar de la base (nunca del dispositivo) los registros que queden fuera de la carpeta o cuyos archivos ya no existan.

### Part 6 — Motor de sincronización
- Implementar la comparación de canciones.
- Detectar canciones faltantes.
- Mostrar los resultados de la verificación.
- Implementar el botón de verificación manual.
- Implementar la confirmación antes de descargar.

### Part 7 — Sistema de descargas
- Integrar fuentes autorizadas de audio.
- Implementar la cola de descargas.
- Mostrar el progreso.
- Gestionar errores y reintentos.
- Guardar los archivos en la misma carpeta elegida para la biblioteca.
- Actualizar la biblioteca.

### Part 8 — Finalización y pruebas
- Implementar el historial.
- Implementar las notificaciones.
- Optimizar el rendimiento.
- Realizar pruebas generales.
- Corregir errores.
- Generar el APK de producción.

## 5. Consideraciones generales

- La aplicación estará orientada inicialmente a Android.
- No requerirá registro ni autenticación de usuario.
- Toda la información de la aplicación se almacenará localmente.
- Las playlists se vincularán mediante URL.
- La verificación de canciones será manual inicialmente.
- Las descargas se realizarán desde fuentes autorizadas.
- La aplicación podrá funcionar sin conexión para consultar la biblioteca local y su historial.
- Se necesitará conexión a Internet para consultar playlists y obtener archivos musicales.
- El proyecto no tendrá costos recurrentes de infraestructura.

---

**Nombre del proyecto:** NexoraSync

**Plataforma:** Android

**Framework:** Flutter

**Lenguaje:** Dart

**Tipo de aplicación:** Gestor local de sincronización de bibliotecas musicales