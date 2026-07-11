import 'package:flutter/material.dart' hide Route;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/drift.dart' show Value;

import '../../../core/db/app_database.dart';
import '../../../core/db/daos/routes_dao.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/services/image_storage_service.dart';
import '../../../core/utils/date_formatting.dart';
import '../../../core/widgets/archived_badge.dart';
import '../../../core/widgets/confirm_delete_dialog.dart';
import '../../../core/widgets/log_entry_edit_dialog.dart';
import '../../../core/widgets/v_rating_badge.dart';
import '../application/routes_providers.dart';

class RouteDetailScreen extends ConsumerWidget {
  const RouteDetailScreen({super.key, required this.routeId});

  final int routeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routeAsync = ref.watch(routeProvider(routeId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Route'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push('/routes/$routeId/edit'),
          ),
        ],
      ),
      body: routeAsync.when(
        data: (route) {
          if (route == null) {
            return const Center(child: Text('Route not found'));
          }
          return _RouteDetailBody(route: route);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _RouteDetailBody extends ConsumerWidget {
  const _RouteDetailBody({required this.route});

  final Route route;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(routeStatsProvider(route.id));
    final historyAsync = ref.watch(routeHistoryProvider(route.id));
    final dirAsync = ref.watch(imagesDirPathProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Stack(
          children: [
            _RoutePhoto(imagePath: route.imagePath, dirAsync: dirAsync),
            Positioned(
              top: 8,
              left: 8,
              child: VRatingBadge(vGrade: route.vGrade),
            ),
            if (route.isArchived)
              const Positioned(top: 8, right: 8, child: ArchivedBadge()),
          ],
        ),
        const SizedBox(height: 16),
        Text(route.name, style: Theme.of(context).textTheme.headlineSmall),
        if (route.notes != null && route.notes!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(route.notes!),
        ],
        const SizedBox(height: 16),
        statsAsync.when(
          data: (stats) => _StatsCard(stats: stats),
          loading: () => const SizedBox.shrink(),
          error: (_, _) => const SizedBox.shrink(),
        ),
        const SizedBox(height: 24),
        Text('History', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        historyAsync.when(
          data: (history) {
            if (history.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('No visits logged for this route yet.'),
              );
            }
            return Column(
              children: [
                for (final entry in history)
                  _HistoryTile(entry: entry, routeName: route.name),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Error: $e'),
        ),
      ],
    );
  }
}

class _RoutePhoto extends StatelessWidget {
  const _RoutePhoto({required this.imagePath, required this.dirAsync});

  final String? imagePath;
  final AsyncValue<String> dirAsync;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final path = imagePath;
    if (path == null) {
      return Container(
        height: 220,
        width: double.infinity,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(Icons.terrain, size: 48, color: scheme.onSurfaceVariant),
      );
    }
    return dirAsync.when(
      data: (dirPath) => ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(
          resolveImageFile(dirPath, path),
          height: 220,
          width: double.infinity,
          fit: BoxFit.cover,
        ),
      ),
      loading: () => Container(height: 220, color: scheme.surfaceContainerHigh),
      error: (_, _) => Container(height: 220, color: scheme.surfaceContainerHigh),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.stats});

  final RouteStats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rate = stats.completionRate;
    return Card(
      color: scheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _Stat(label: 'Sends', value: '${stats.totalSends}', color: scheme.tertiary),
            _Stat(label: 'Fails', value: '${stats.totalFails}', color: scheme.error),
            _Stat(
              label: 'Completion',
              value: rate == null ? '—' : '${(rate * 100).round()}%',
              color: scheme.primary,
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(label, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}

class _HistoryTile extends ConsumerWidget {
  const _HistoryTile({required this.entry, required this.routeName});

  final RouteHistoryEntry entry;
  final String routeName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final dateStr = formatDate(entry.visitDate);

    return Dismissible(
      key: ValueKey(entry.log.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        color: scheme.error,
        child: Icon(Icons.delete_outline, color: scheme.onError),
      ),
      confirmDismiss: (_) => showConfirmDeleteDialog(
        context,
        title: 'Delete this entry?',
        message: 'Removes this log entry from $dateStr for $routeName.',
      ),
      onDismissed: (_) {
        ref.read(appDatabaseProvider).visitsDao.deleteLogEntry(entry.log.id);
      },
      child: ListTile(
        title: Text(dateStr),
        subtitle: (entry.log.notes != null && entry.log.notes!.isNotEmpty)
            ? Text(entry.log.notes!)
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${entry.log.sends} sends',
              style: TextStyle(color: scheme.tertiary, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 8),
            Text(
              '${entry.log.fails} fails',
              style: TextStyle(color: scheme.error, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        onTap: () async {
          final result = await showLogEntryEditDialog(
            context,
            routeName: routeName,
            initialSends: entry.log.sends,
            initialFails: entry.log.fails,
            initialNotes: entry.log.notes,
          );
          if (result == null) return;
          await ref.read(appDatabaseProvider).visitsDao.updateLogEntry(
            VisitRouteLogsCompanion(
              id: Value(entry.log.id),
              sends: Value(result.sends),
              fails: Value(result.fails),
              notes: Value(result.notes),
            ),
          );
        },
      ),
    );
  }
}
