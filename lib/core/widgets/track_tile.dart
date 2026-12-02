import 'package:material_ui/material_ui.dart';

import '../domain/track.dart';
import '../utils/formatters.dart';

class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    this.leading,
    this.trailing,
    this.showDivider = false,
  });

  final Track track;
  final Widget? leading;
  final Widget? trailing;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          dense: true,
          leading:
              leading ??
              Icon(
                Icons.music_note_outlined,
                size: 20,
                color: theme.colorScheme.onSurfaceVariant,
              ),
          title: Text(
            track.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          subtitle: Text(
            '${track.artist} · ${track.album}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          trailing:
              trailing ??
              Text(
                formatDuration(track.duration),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
        ),
        if (showDivider) const Divider(),
      ],
    );
  }
}
