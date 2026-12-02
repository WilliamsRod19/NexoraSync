import 'package:material_ui/material_ui.dart';

import '../../downloads/presentation/downloads_screen.dart';
import '../../history/presentation/history_screen.dart';
import '../../library/presentation/library_screen.dart';
import '../../playlists/presentation/add_playlist_sheet.dart';
import '../../playlists/presentation/playlists_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../sync/presentation/sync_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _titles = [
    'Playlists',
    'Biblioteca',
    'Sincronizar',
    'Descargas',
  ];

  static const _screens = <Widget>[
    PlaylistsScreen(),
    LibraryScreen(),
    SyncScreen(),
    DownloadsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Historial',
            onPressed: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const HistoryScreen()));
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Ajustes',
            onPressed: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
            },
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: _screens),
      floatingActionButton: _index == 0
          ? FloatingActionButton.extended(
              onPressed: () => showAddPlaylistSheet(context),
              icon: const Icon(Icons.add),
              label: const Text('Agregar'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.queue_music_outlined),
            selectedIcon: Icon(Icons.queue_music),
            label: 'Playlists',
          ),
          NavigationDestination(
            icon: Icon(Icons.library_music_outlined),
            selectedIcon: Icon(Icons.library_music),
            label: 'Biblioteca',
          ),
          NavigationDestination(icon: Icon(Icons.sync), label: 'Sincronizar'),
          NavigationDestination(
            icon: Icon(Icons.download_outlined),
            selectedIcon: Icon(Icons.download),
            label: 'Descargas',
          ),
        ],
      ),
    );
  }
}
