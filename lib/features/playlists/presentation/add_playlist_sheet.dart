import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/app_config.dart';
import '../domain/playlist.dart';
import '../domain/playlist_import_exception.dart';
import 'providers/playlist_import_providers.dart';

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
  bool _loading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    if (_loading) return;
    setState(() {
      _platform = detectPlatform(value);
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_loading) return;

    final url = _controller.text.trim();
    if (!isValidPlaylistUrl(url)) {
      setState(() {
        _error = 'Ingresá una URL válida de YouTube o Spotify.';
      });
      return;
    }

    if (detectPlatform(url) == MusicPlatform.spotify) {
      setState(() {
        _error =
            'La integración con Spotify todavía no está disponible. '
            'Usá un enlace de YouTube.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final playlist = await ref
          .read(playlistImportServiceProvider)
          .importFromUrl(url);
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${playlist.name}: ${playlist.trackCount} canciones importadas',
          ),
        ),
      );
    } on PlaylistImportException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'No se pudo importar la playlist.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final missingKey = kDebugMode && !AppConfig.hasYouTubeApiKey;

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
            'Pegá el enlace de una playlist pública o no listada de YouTube.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (missingKey) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Falta YOUTUBE_API_KEY. Compilá con '
                '--dart-define=YOUTUBE_API_KEY=... para importar.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          TextField(
            controller: _controller,
            autofocus: true,
            enabled: !_loading,
            keyboardType: TextInputType.url,
            onChanged: _onChanged,
            decoration: InputDecoration(
              hintText: 'https://www.youtube.com/playlist?list=...',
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
            onPressed: _loading ? null : _submit,
            child: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Vincular playlist'),
          ),
        ],
      ),
    );
  }
}
