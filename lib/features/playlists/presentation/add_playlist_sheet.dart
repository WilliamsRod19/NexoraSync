import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/playlist.dart';
import 'providers/playlists_provider.dart';

Future<void> showAddPlaylistSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const AddPlaylistSheet(),
  );
}

class AddPlaylistSheet extends ConsumerStatefulWidget {
  const AddPlaylistSheet({super.key});

  @override
  ConsumerState<AddPlaylistSheet> createState() => _AddPlaylistSheetState();
}

class _AddPlaylistSheetState extends ConsumerState<AddPlaylistSheet> {
  final _controller = TextEditingController();
  String? _error;
  MusicPlatform _platform = MusicPlatform.unknown;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() {
      _platform = detectPlatform(value);
      _error = null;
    });
  }

  Future<void> _submit() async {
    final url = _controller.text.trim();
    if (!isValidPlaylistUrl(url)) {
      setState(() {
        _error = 'Ingresá una URL válida de YouTube o Spotify.';
      });
      return;
    }

    final platform = detectPlatform(url);
    final playlist = Playlist(
      id: 'p-${DateTime.now().microsecondsSinceEpoch}',
      name: 'Playlist de ${platform.label}',
      url: url,
      platform: platform,
      tracks: const [],
    );

    await ref.read(playlistsProvider.notifier).add(playlist);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text('${playlist.name} vinculada')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Agregar playlist',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Pegá el enlace de una playlist pública de YouTube o Spotify.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.url,
            onChanged: _onChanged,
            decoration: InputDecoration(
              hintText: 'https://...',
              errorText: _error,
              prefixIcon: const Icon(Icons.link),
              suffixIcon: _platform == MusicPlatform.unknown
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Center(
                        widthFactor: 1,
                        child: Text(
                          _platform.label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _submit,
            child: const Text('Vincular playlist'),
          ),
        ],
      ),
    );
  }
}
