import 'package:flutter/material.dart' hide Route;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/drift.dart' show Value;

import 'dart:async';

import '../../../core/db/app_database.dart';
import '../../../core/db/daos/visits_dao.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/utils/date_formatting.dart';
import '../../../core/utils/duration_formatting.dart';
import '../../../core/widgets/archived_badge.dart';
import '../../../core/widgets/confirm_delete_dialog.dart';
import '../../../core/widgets/duration_edit_dialog.dart';
import '../../../core/widgets/log_entry_edit_dialog.dart';
import '../../../core/widgets/v_rating_badge.dart';
import '../application/visits_providers.dart';

class VisitDetailScreen extends ConsumerWidget {
  const VisitDetailScreen({super.key, required this.visitId});

  final int visitId;

  Future<void> _deleteVisit(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDeleteDialog(
      context,
      title: 'Delete this visit?',
      message: 'Removes this visit and all of its logged routes. This cannot be undone.',
    );
    if (!confirmed) return;
    await ref.read(appDatabaseProvider).visitsDao.deleteVisit(visitId);
    if (context.mounted) context.pop();
  }

  Future<void> _addRoute(BuildContext context, WidgetRef ref) async {
    final db = ref.read(appDatabaseProvider);
    final currentLogs = await db.visitsDao.getVisitLogs(visitId);
    final excludeIds = currentLogs.map((e) => e.route.id).toSet();
    final allRoutes = await db.routesDao.getAllRoutes();
    final available = allRoutes.where((r) => !excludeIds.contains(r.id)).toList();

    if (!context.mounted) return;
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All routes are already logged for this visit.')),
      );
      return;
    }

    final selected = await showModalBottomSheet<Route>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final route in available)
              ListTile(
                title: Text(route.name),
                subtitle: route.isArchived ? const ArchivedBadge() : null,
                trailing: VRatingBadge(vGrade: route.vGrade),
                onTap: () => Navigator.of(context).pop(route),
              ),
          ],
        ),
      ),
    );
    if (selected == null || !context.mounted) return;

    final result = await showLogEntryEditDialog(
      context,
      routeName: selected.name,
      initialSends: 0,
      initialFails: 0,
      initialNotes: null,
    );
    if (result == null) return;

    await db.visitsDao.addLogEntry(
      VisitRouteLogsCompanion.insert(
        visitId: visitId,
        routeId: selected.id,
        sends: Value(result.sends),
        fails: Value(result.fails),
        notes: Value(result.notes),
      ),
    );
  }

  Future<void> _finishVisit(BuildContext context, WidgetRef ref, Visit visit) async {
    final elapsed = DateTime.now().difference(visit.date).inMinutes;
    final clamped = elapsed.clamp(0, maxVisitDurationMinutes);
    await ref
        .read(appDatabaseProvider)
        .visitsDao
        .finalizeVisit(visitId, durationMinutes: clamped);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visitAsync = ref.watch(visitProvider(visitId));
    final currentVisit = visitAsync.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Visit'),
        actions: [
          if (currentVisit?.isActive ?? false)
            TextButton(
              onPressed: () => _finishVisit(context, ref, currentVisit!),
              child: const Text('Finish Visit'),
            ),
          IconButton(
            icon: Icon(
              Icons.delete_outline,
              color: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => _deleteVisit(context, ref),
          ),
        ],
      ),
      body: visitAsync.when(
        data: (visit) {
          if (visit == null) {
            return const Center(child: Text('Visit not found'));
          }
          return _VisitDetailBody(visit: visit);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addRoute(context, ref),
        tooltip: 'Add route',
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _VisitDetailBody extends ConsumerStatefulWidget {
  const _VisitDetailBody({required this.visit});

  final Visit visit;

  @override
  ConsumerState<_VisitDetailBody> createState() => _VisitDetailBodyState();
}

class _VisitDetailBodyState extends ConsumerState<_VisitDetailBody> {
  Timer? _ticker;
  Duration _elapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant _VisitDetailBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTicker();
  }

  static const _maxElapsed = Duration(minutes: maxVisitDurationMinutes);

  void _syncTicker() {
    if (widget.visit.isActive) {
      _elapsed = DateTime.now().difference(widget.visit.date);
      if (_elapsed >= _maxElapsed) _elapsed = _maxElapsed;
      _ticker ??= Timer.periodic(const Duration(seconds: 1), (timer) {
        final next = DateTime.now().difference(widget.visit.date);
        setState(() => _elapsed = next >= _maxElapsed ? _maxElapsed : next);
        if (next >= _maxElapsed) timer.cancel();
      });
    } else {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _changeDate(BuildContext context, WidgetRef ref) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: widget.visit.date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked == null) return;
    await ref
        .read(appDatabaseProvider)
        .visitsDao
        .updateVisitDate(widget.visit.id, DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _changeDuration(BuildContext context, WidgetRef ref) async {
    final result = await showDurationEditDialog(
      context,
      initialMinutes: widget.visit.durationMinutes ?? 0,
    );
    if (result == null) return;
    await ref
        .read(appDatabaseProvider)
        .visitsDao
        .updateVisitDuration(widget.visit.id, result);
  }

  @override
  Widget build(BuildContext context) {
    final visit = widget.visit;
    final logsAsync = ref.watch(visitLogsProvider(visit.id));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.calendar_today_outlined),
          title: Text(formatDate(visit.date)),
          subtitle: visit.isActive ? const Text('In progress') : null,
          trailing: TextButton(
            onPressed: () => _changeDate(context, ref),
            child: const Text('Change'),
          ),
        ),
        if (visit.isActive)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.timer_outlined),
            title: Text(
              formatStopwatch(_elapsed),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            subtitle: const Text('Timer running'),
          )
        else
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.timer_outlined),
            title: Text(
              visit.durationMinutes != null
                  ? formatDurationMinutes(visit.durationMinutes!)
                  : 'Not set',
            ),
            subtitle: const Text('Duration'),
            trailing: TextButton(
              onPressed: () => _changeDuration(context, ref),
              child: Text(visit.durationMinutes != null ? 'Change' : 'Add'),
            ),
          ),
        const Divider(),
        Text('Routes logged', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        logsAsync.when(
          data: (logs) {
            if (logs.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('No routes logged for this visit yet. Tap + to add one.'),
              );
            }
            return Column(
              children: [for (final entry in logs) _VisitLogTile(entry: entry)],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Error: $e'),
        ),
      ],
    );
  }
}

class _VisitLogTile extends ConsumerWidget {
  const _VisitLogTile({required this.entry});

  final VisitLogEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final route = entry.route;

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
        title: 'Remove this route?',
        message: 'Removes ${route.name} from this visit.',
      ),
      onDismissed: (_) {
        ref.read(appDatabaseProvider).visitsDao.deleteLogEntry(entry.log.id);
      },
      child: ListTile(
        leading: VRatingBadge(vGrade: route.vGrade),
        title: Text(route.name),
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
            routeName: route.name,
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
