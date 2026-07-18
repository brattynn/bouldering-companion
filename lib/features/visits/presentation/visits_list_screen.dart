import 'package:flutter/material.dart' hide Route;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:go_router/go_router.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/utils/date_formatting.dart';
import '../../../core/utils/duration_formatting.dart';
import '../../../core/widgets/backup_settings_button.dart';
import '../../../core/widgets/confirm_delete_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../application/visits_providers.dart';

class VisitsListScreen extends ConsumerWidget {
  const VisitsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visitsAsync = ref.watch(visitsListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Visits'),
        actions: const [BackupSettingsButton()],
      ),
      body: Column(
        children: [
          const _TotalClimbTimeCard(),
          const _CountHeader(),
          Expanded(
            child: visitsAsync.when(
              data: (visits) {
                if (visits.isEmpty) {
                  return const EmptyState(
                    icon: Icons.event_note,
                    message:
                        'No visits logged yet. Head to Log Visit to add one.',
                  );
                }
                return _GroupedVisitsList(visits: visits);
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalClimbTimeCard extends ConsumerWidget {
  const _TotalClimbTimeCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totalMinutes = ref.watch(totalClimbTimeProvider);
    final scheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.timer_outlined, color: scheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    totalMinutes.maybeWhen(
                      data: (v) => formatDurationMinutes(v),
                      orElse: () => '—',
                    ),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: scheme.primary,
                    ),
                  ),
                  Text(
                    'Total Climb Time',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountHeader extends ConsumerWidget {
  const _CountHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final allTime = ref.watch(visitCountAllTimeProvider);
    final year = ref.watch(visitCountYearProvider(now.year));
    final month = ref.watch(
      visitCountMonthProvider((year: now.year, month: now.month)),
    );

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _CountStat(label: 'All-time', value: allTime),
            _CountStat(label: 'This Year', value: year),
            _CountStat(label: 'This Month', value: month),
          ],
        ),
      ),
    );
  }
}

class _CountStat extends StatelessWidget {
  const _CountStat({required this.label, required this.value});

  final String label;
  final AsyncValue<int> value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Text(
          value.maybeWhen(data: (v) => '$v', orElse: () => '—'),
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: scheme.primary,
          ),
        ),
        Text(label, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}

class _GroupedVisitsList extends StatelessWidget {
  const _GroupedVisitsList({required this.visits});

  final List<Visit> visits;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    String? lastMonthKey;
    for (final visit in visits) {
      final monthKey = '${visit.date.year}-${visit.date.month}';
      if (monthKey != lastMonthKey) {
        items.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              formatMonthYear(visit.date),
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
        );
        lastMonthKey = monthKey;
      }
      items.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: _VisitSummaryCard(
            visit: visit,
            onTap: () => context.push('/visits/${visit.id}'),
          ),
        ),
      );
    }
    return ListView(children: items);
  }
}

class _VisitSummaryCard extends ConsumerWidget {
  const _VisitSummaryCard({required this.visit, required this.onTap});

  final Visit visit;
  final VoidCallback onTap;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDeleteDialog(
      context,
      title: 'Delete this visit?',
      message:
          'Removes this visit and all of its logged routes. This cannot be undone.',
    );
    if (!confirmed) return;
    await ref.read(appDatabaseProvider).visitsDao.deleteVisit(visit.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(visitLogsProvider(visit.id));
    final scheme = Theme.of(context).colorScheme;

    return Slidable(
      key: ValueKey(visit.id),
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.5,
        children: [
          SlidableAction(
            onPressed: (_) => onTap(),
            backgroundColor: scheme.secondary,
            foregroundColor: scheme.onSecondary,
            icon: Icons.edit_outlined,
            label: 'Edit',
          ),
          SlidableAction(
            onPressed: (_) => _delete(context, ref),
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
            icon: Icons.delete_outline,
            label: 'Delete',
          ),
        ],
      ),
      child: Card(
        child: ListTile(
          onTap: onTap,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(formatDate(visit.date)),
              if (visit.isActive) ...[
                const SizedBox(width: 8),
                Chip(
                  label: const Text('In progress'),
                  visualDensity: VisualDensity.compact,
                  labelStyle: TextStyle(color: scheme.onPrimaryContainer),
                  backgroundColor: scheme.primaryContainer,
                ),
              ],
            ],
          ),
          subtitle: logsAsync.when(
            data: (logs) => Text(
              '${logs.length} route${logs.length == 1 ? '' : 's'} logged',
            ),
            loading: () => const Text('Loading…'),
            error: (_, _) => const SizedBox.shrink(),
          ),
          trailing: logsAsync.maybeWhen(
            data: (logs) {
              if (logs.isEmpty) return const SizedBox.shrink();
              final sends = logs.fold<int>(0, (sum, e) => sum + e.log.sends);
              final fails = logs.fold<int>(0, (sum, e) => sum + e.log.fails);
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$sends',
                    style: TextStyle(
                      color: scheme.tertiary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(' / ', style: TextStyle(color: scheme.onSurfaceVariant)),
                  Text(
                    '$fails',
                    style: TextStyle(
                      color: scheme.error,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
