import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme_mode_provider.dart';
import '../../../../core/widgets/section_header.dart';
import '../../library/domain/library_scan_exception.dart';
import '../../library/presentation/providers/library_folder_provider.dart';
import '../../library/presentation/providers/library_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final libraryCount = ref.watch(libraryProvider).value?.length ?? 0;
    final folder = ref.watch(libraryFolderProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const SectionHeader(title: 'Apariencia'),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('Sistema')),
              ButtonSegment(value: ThemeMode.light, label: Text('Claro')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Oscuro')),
            ],
            selected: {themeMode},
            showSelectedIcon: false,
            onSelectionChanged: (selection) {
              ref.read(themeModeProvider.notifier).setMode(selection.first);
            },
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Almacenamiento'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.folder_outlined),
                  title: const Text('Ubicación'),
                  subtitle: Text(
                    folder?.readablePath ?? 'Sin carpeta elegida',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: TextButton(
                    onPressed: () => _chooseFolder(context, ref),
                    child: Text(folder == null ? 'Elegir' : 'Cambiar'),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.download_outlined),
                  title: const Text('Descargas'),
                  subtitle: const Text(
                    'Se guardan en la misma carpeta de la biblioteca.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Biblioteca'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.library_music_outlined),
                  title: const Text('Canciones locales'),
                  trailing: Text('$libraryCount'),
                ),
                const Divider(),
                const ListTile(
                  leading: Icon(Icons.schedule),
                  title: Text('Último escaneo'),
                  trailing: Text('hace 2 días'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Acerca de'),
          Card(
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('Versión'),
                  trailing: Text('1.0.0'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Requisitos'),
                  subtitle: const Text('docs/requirements.md'),
                  onTap: () => _comingSoon(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _chooseFolder(BuildContext context, WidgetRef ref) async {
    try {
      final result = await ref
          .read(libraryFolderProvider.notifier)
          .chooseFolder();
      if (!context.mounted || result == null) return;
      final name = result.folder.displayName;
      final removed = result.removedFromDatabase;
      final message = removed == 0
          ? 'Carpeta elegida: $name. Escaneá desde la biblioteca para '
                'actualizarla.'
          : 'Carpeta elegida: $name. '
                '$removed ${removed == 1 ? 'registro quitado' : 'registros quitados'} '
                'de la biblioteca (base de datos). No se borró ningún archivo '
                'del dispositivo.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } on LibraryFolderException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('No se pudo elegir la carpeta: $error')),
        );
    }
  }

  void _comingSoon(BuildContext context) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Próximamente')));
  }
}
