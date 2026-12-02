import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../domain/history_entry.dart';
import 'providers/history_provider.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(historyProvider);

    if (entries.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Historial')),
        body: const EmptyState(
          icon: Icons.history,
          title: 'Sin actividad',
          message: 'Las verificaciones y descargas aparecerán acá.',
        ),
      );
    }

    final grouped = <String, List<HistoryEntry>>{};
    for (final entry in entries) {
      grouped
          .putIfAbsent(formatDateLabel(entry.timestamp), () => [])
          .add(entry);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Historial')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          for (final group in grouped.entries) ...[
            SectionHeader(title: group.key),
            for (final entry in group.value) _HistoryTile(entry: entry),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.entry});

  final HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = switch (entry.status) {
      HistoryStatus.success => theme.colorScheme.primary,
      HistoryStatus.partial => theme.colorScheme.tertiary,
      HistoryStatus.failed => theme.colorScheme.error,
    };
    final icon = switch (entry.type) {
      HistoryType.verification => Icons.sync,
      HistoryType.download => Icons.download_outlined,
    };

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Icon(icon, color: color),
      title: Text(entry.title),
      subtitle: Text(entry.subtitle),
      trailing: Text(
        formatTime(entry.timestamp),
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
