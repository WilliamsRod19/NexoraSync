import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart'
    show openAppSettings;

import '../../../../core/domain/track.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/track_tile.dart';
import '../domain/audio_scan.dart';
import '../domain/library_folder.dart';
import '../domain/library_scan_exception.dart';
import 'providers/library_folder_provider.dart';
import 'providers/library_provider.dart';
import 'providers/library_scan_provider.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(libraryProvider);
    final folderAsync = ref.watch(libraryFolderProvider);
    final duplicates =
        ref.watch(libraryDuplicatesProvider).value ?? const <DuplicateGroup>[];
    final scanState = ref.watch(libraryScanProvider);

    ref.listen<LibraryScanState>(libraryScanProvider, (previous, next) {
      switch (next) {
        case LibraryScanSuccess(:final result):
          _showSnackBar(_scanSummary(result));
        case LibraryScanPermissionDenied(:final permanentlyDenied):
          _showPermissionSnackBar(permanentlyDenied);
        case LibraryScanFailure(:final message):
          _showSnackBar(message);
        case LibraryScanIdle():
        case LibraryScanRunning():
          break;
      }
    });

    if (folderAsync.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (folderAsync.hasError) {
      return EmptyState(
        icon: Icons.folder_off_outlined,
        title: 'No se pudo cargar la carpeta',
        message: '${folderAsync.error}',
      );
    }

    final folder = folderAsync.value;
    return library.when(
      data: (tracks) =>
          _buildLibrary(context, tracks, duplicates, scanState, folder),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => EmptyState(
        icon: Icons.error_outline,
        title: 'No se pudo cargar la biblioteca',
        message: '$error',
      ),
    );
  }

  Widget _buildLibrary(
    BuildContext context,
    List<Track> library,
    List<DuplicateGroup> duplicates,
    LibraryScanState scanState,
    LibraryFolder? folder,
  ) {
    final theme = Theme.of(context);
    final isScanning = scanState is LibraryScanRunning;
    final normalizedQuery = _query.trim().toLowerCase();
    final filtered = normalizedQuery.isEmpty
        ? library
        : library
              .where(
                (track) => '${track.title} ${track.artist} ${track.album}'
                    .toLowerCase()
                    .contains(normalizedQuery),
              )
              .toList(growable: false);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${library.length} canciones',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Biblioteca local',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: isScanning || folder == null ? null : _scan,
              icon: isScanning
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh, size: 18),
              label: Text(isScanning ? 'Escaneando' : 'Reescanear'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _FolderCard(
          folder: folder,
          isBusy: isScanning,
          onChoose: () => unawaited(_chooseFolder()),
        ),
        if (scanState is LibraryScanRunning) ...[
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: scanState.progress,
              minHeight: 4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            scanState.total > 0
                ? '${scanState.processed} de ${scanState.total} archivos'
                : 'Buscando archivos de audio en la carpeta…',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        if (scanState is LibraryScanPermissionDenied)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: _ScanNotice(
              icon: Icons.lock_outline,
              title: scanState.permanentlyDenied
                  ? 'Permiso de audio bloqueado'
                  : 'Permiso de audio necesario',
              message: LibraryPermissionException(
                permanentlyDenied: scanState.permanentlyDenied,
              ).message,
              actionLabel: scanState.permanentlyDenied ? 'Abrir ajustes' : null,
              onAction: scanState.permanentlyDenied
                  ? () => unawaited(openAppSettings())
                  : null,
            ),
          ),
        if (scanState is LibraryScanFailure)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: _ScanNotice(
              icon: Icons.error_outline,
              title: 'No se pudo completar el escaneo',
              message: scanState.message,
            ),
          ),
        if (folder == null)
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: EmptyState(
              icon: Icons.folder_open,
              title: 'Elegí una carpeta',
              message:
                  'NexoraSync solo escanea y descarga en la carpeta que '
                  'elijas. Así no aparecen audios de otras apps como '
                  'WhatsApp.',
              action: FilledButton.icon(
                onPressed: isScanning ? null : () => unawaited(_chooseFolder()),
                icon: const Icon(Icons.folder_open),
                label: const Text('Elegir carpeta'),
              ),
            ),
          )
        else ...[
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              hintText: 'Buscar por título, artista o álbum',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 20),
          if (library.isEmpty)
            EmptyState(
              icon: Icons.library_music_outlined,
              title: 'Biblioteca vacía',
              message:
                  'Escaneá la carpeta "${folder.displayName}" para registrar '
                  'las canciones que tenés ahí.',
              action: FilledButton.icon(
                onPressed: isScanning ? null : _scan,
                icon: const Icon(Icons.manage_search),
                label: const Text('Escanear carpeta'),
              ),
            )
          else if (filtered.isEmpty)
            const EmptyState(
              icon: Icons.search_off,
              title: 'Sin resultados',
              message: 'Probá con otro término de búsqueda.',
            )
          else ...[
            if (duplicates.isNotEmpty && normalizedQuery.isEmpty) ...[
              SectionHeader(
                title: 'Posibles duplicados',
                trailing: Text(
                  '${duplicates.length}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              for (final group in duplicates) _DuplicateCard(group: group),
              const SizedBox(height: 20),
            ],
            for (var index = 0; index < filtered.length; index++)
              TrackTile(
                track: filtered[index],
                leading: Icon(
                  Icons.check_circle_outline,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                showDivider: index < filtered.length - 1,
              ),
          ],
        ],
      ],
    );
  }

  void _scan() {
    unawaited(ref.read(libraryScanProvider.notifier).scan());
  }

  Future<void> _chooseFolder() async {
    try {
      final result = await ref
          .read(libraryFolderProvider.notifier)
          .chooseFolder();
      if (!mounted || result == null) return;
      ref.read(libraryScanProvider.notifier).reset();
      _showSnackBar(_folderChosenMessage(result));
    } on LibraryFolderException catch (error) {
      if (mounted) _showSnackBar(error.message);
    } catch (error) {
      if (mounted) _showSnackBar('No se pudo elegir la carpeta: $error');
    }
  }

  String _folderChosenMessage(FolderSelectionResult result) {
    final name = result.folder.displayName;
    if (result.removedFromDatabase == 0) {
      return 'Carpeta elegida: $name. Escaneá para actualizar la biblioteca.';
    }

    final count = result.removedFromDatabase;
    final records = count == 1
        ? '1 registro quitado de la biblioteca (base de datos)'
        : '$count registros quitados de la biblioteca (base de datos)';
    return 'Carpeta elegida: $name. $records. No se borró ningún archivo '
        'del dispositivo. Escaneá para actualizar la biblioteca.';
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _showPermissionSnackBar(bool permanentlyDenied) {
    if (!mounted) return;
    final permission = LibraryPermissionException(
      permanentlyDenied: permanentlyDenied,
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(permission.message),
          duration: const Duration(seconds: 7),
          action: SnackBarAction(
            label: permanentlyDenied ? 'Ajustes' : 'Reintentar',
            onPressed: permanentlyDenied
                ? () => unawaited(openAppSettings())
                : _scan,
          ),
        ),
      );
  }

  String _scanSummary(LibraryScanResult result) {
    final parts = <String>[
      '${result.scanned} '
          '${result.scanned == 1 ? 'canción escaneada' : 'canciones escaneadas'}',
    ];
    if (result.added > 0) {
      parts.add(result.added == 1 ? '1 nueva' : '${result.added} nuevas');
    }
    if (result.updated > 0) {
      parts.add(
        result.updated == 1
            ? '1 actualizada'
            : '${result.updated} actualizadas',
      );
    }
    if (result.removed > 0) {
      parts.add(
        result.removed == 1
            ? '1 registro quitado de la biblioteca (base de datos)'
            : '${result.removed} registros quitados de la biblioteca '
                  '(base de datos)',
      );
    }
    if (result.duplicateGroups > 0) {
      parts.add(
        result.duplicateGroups == 1
            ? '1 grupo duplicado'
            : '${result.duplicateGroups} grupos duplicados',
      );
    }

    final summary = parts.join(' · ');
    if (result.removed == 0) return summary;
    return '$summary. No se borró ningún archivo del dispositivo.';
  }
}

class _FolderCard extends StatelessWidget {
  const _FolderCard({
    required this.folder,
    required this.isBusy,
    required this.onChoose,
  });

  final LibraryFolder? folder;
  final bool isBusy;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = folder;

    return Card(
      child: ListTile(
        leading: Icon(
          selected == null ? Icons.folder_off_outlined : Icons.folder_outlined,
          color: selected == null
              ? theme.colorScheme.error
              : theme.colorScheme.primary,
        ),
        title: Text(selected?.displayName ?? 'Sin carpeta elegida'),
        subtitle: Text(
          selected?.readablePath ??
              'El escaneo y las descargas se limitan a la carpeta que elijas.',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: TextButton(
          onPressed: isBusy ? null : onChoose,
          child: Text(selected == null ? 'Elegir' : 'Cambiar'),
        ),
      ),
    );
  }
}

class _DuplicateCard extends StatelessWidget {
  const _DuplicateCard({required this.group});

  final DuplicateGroup group;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ExpansionTile(
          leading: Icon(
            Icons.content_copy_outlined,
            size: 20,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          title: Text(
            group.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          subtitle: Text(
            '${group.artist} · ${group.files.length} archivos',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          childrenPadding: const EdgeInsets.only(bottom: 8),
          children: [
            for (final file in group.files)
              ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: const Icon(Icons.audio_file_outlined, size: 18),
                title: Text(
                  file.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  file.path,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ScanNotice extends StatelessWidget {
  const _ScanNotice({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        leading: Icon(icon, color: theme.colorScheme.error),
        title: Text(title),
        subtitle: Text(message),
        trailing: actionLabel == null
            ? null
            : TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ),
    );
  }
}
