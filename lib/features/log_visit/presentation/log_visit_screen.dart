import 'package:flutter/material.dart' hide Route;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/drift.dart' show Value;

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/services/image_storage_service.dart';
import '../../../core/utils/date_formatting.dart';
import '../../../core/utils/duration_formatting.dart';
import '../../../core/widgets/archived_badge.dart';
import '../../../core/widgets/backup_settings_button.dart';
import '../../../core/widgets/duration_edit_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/log_entry_edit_dialog.dart';
import '../../../core/widgets/v_rating_badge.dart';
import '../../routes/application/routes_providers.dart';
import '../../visits/application/visits_providers.dart';

class LogVisitScreen extends ConsumerStatefulWidget {
  const LogVisitScreen({super.key});

  @override
  ConsumerState<LogVisitScreen> createState() => _LogVisitScreenState();
}

class _LogVisitScreenState extends ConsumerState<LogVisitScreen> {
  DateTime _selectedDate = _today();
  int? _durationMinutes;
  final Map<int, LogEntryEditResult> _draft = {};
  bool _saving = false;

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked == null) return;
    setState(() {
      _selectedDate = DateTime(picked.year, picked.month, picked.day);
    });
  }

  Future<void> _pickDuration() async {
    final result = await showDurationEditDialog(
      context,
      initialMinutes: _durationMinutes ?? 0,
    );
    if (result == null) return;
    setState(() => _durationMinutes = result);
  }

  Future<void> _editRoute(Route route) async {
    final existing = _draft[route.id];
    final result = await showLogEntryEditDialog(
      context,
      routeName: route.name,
      initialSends: existing?.sends ?? 0,
      initialFails: existing?.fails ?? 0,
      initialNotes: existing?.notes,
    );
    if (result == null) return;
    setState(() => _draft[route.id] = result);
  }

  void _clearRoute(int routeId) {
    setState(() => _draft.remove(routeId));
  }

  Future<void> _startOrContinueVisit(Visit? active) async {
    final db = ref.read(appDatabaseProvider);
    final visitId = active?.id ?? await db.visitsDao.startVisit();
    if (!mounted) return;
    context.push('/visits/$visitId');
  }

  Future<void> _saveVisit() async {
    if (_draft.isEmpty) return;
    setState(() => _saving = true);

    final db = ref.read(appDatabaseProvider);
    await db.visitsDao.logVisit(
      date: _selectedDate,
      durationMinutes: _durationMinutes,
      routeLogs: [
        for (final entry in _draft.entries)
          VisitRouteLogsCompanion.insert(
            visitId: 0,
            routeId: entry.key,
            sends: Value(entry.value.sends),
            fails: Value(entry.value.fails),
            notes: Value(entry.value.notes),
          ),
      ],
    );

    if (!mounted) return;
    setState(() {
      _draft.clear();
      _selectedDate = _today();
      _durationMinutes = null;
      _saving = false;
    });

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Visit logged.')));
  }

  @override
  Widget build(BuildContext context) {
    final routesAsync = ref.watch(routesListProvider);
    final activeVisitAsync = ref.watch(activeVisitProvider);
    final baseTextTheme = Theme.of(context).textTheme;
    // Bumped up from the Material defaults per user feedback that this
    // screen's text read too small.
    final textTheme = baseTextTheme.copyWith(
      titleSmall: baseTextTheme.titleSmall?.copyWith(
        fontSize: (baseTextTheme.titleSmall?.fontSize ?? 14) + 2,
      ),
      titleMedium: baseTextTheme.bodyLarge?.copyWith(
        fontSize: (baseTextTheme.bodyLarge?.fontSize ?? 16) + 2,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        fontSize: (baseTextTheme.bodyMedium?.fontSize ?? 14) + 2,
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Log Visit'),
        actions: const [BackupSettingsButton()],
      ),
      body: Column(
        children: [
          activeVisitAsync.when(
            data: (active) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: FilledButton.icon(
                onPressed: () => _startOrContinueVisit(active),
                icon: Icon(active == null ? Icons.play_arrow : Icons.terrain),
                label: Text(
                  active == null
                      ? 'Start Visit'
                      : 'Continue Active Visit (${formatDate(active.date)})',
                ),
              ),
            ),
            loading: () => const SizedBox.shrink(),
            error: (e, _) => const SizedBox.shrink(),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Text(
              'Or log a past visit:',
              style: textTheme.titleSmall,
            ),
          ),
          ListTile(
            dense: true,
            leading: const Icon(Icons.calendar_today_outlined),
            title: Text(formatDate(_selectedDate), style: textTheme.titleMedium),
            subtitle: Text('Visit date', style: textTheme.bodyMedium),
            trailing: TextButton(
              onPressed: _pickDate,
              child: Text('Change', style: textTheme.titleSmall),
            ),
            onTap: _pickDate,
          ),
          ListTile(
            dense: true,
            leading: const Icon(Icons.timer_outlined),
            title: Text(
              _durationMinutes != null
                  ? formatDurationMinutes(_durationMinutes!)
                  : 'Not set',
              style: textTheme.titleMedium,
            ),
            subtitle: Text('Visit duration (optional)', style: textTheme.bodyMedium),
            trailing: TextButton(
              onPressed: _pickDuration,
              child: Text(
                _durationMinutes != null ? 'Change' : 'Add',
                style: textTheme.titleSmall,
              ),
            ),
            onTap: _pickDuration,
          ),
          const Divider(height: 1),
          Expanded(
            child: routesAsync.when(
              data: (routes) {
                if (routes.isEmpty) {
                  return const EmptyState(
                    icon: Icons.terrain,
                    message:
                        'Add some routes first, then come back here to '
                        'log a visit.',
                  );
                }
                return ListView.builder(
                  itemCount: routes.length,
                  itemBuilder: (context, index) {
                    final route = routes[index];
                    return _RouteLogTile(
                      route: route,
                      draft: _draft[route.id],
                      onTap: () => _editRoute(route),
                      onClear: () => _clearRoute(route.id),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: (_draft.isEmpty || _saving) ? null : _saveVisit,
            child: Text(
              _saving
                  ? 'Saving…'
                  : _draft.isEmpty
                  ? 'Select routes to log'
                  : 'Save Visit (${_draft.length} route${_draft.length == 1 ? '' : 's'})',
            ),
          ),
        ),
      ),
    );
  }
}

class _RouteLogTile extends ConsumerWidget {
  const _RouteLogTile({
    required this.route,
    required this.draft,
    required this.onTap,
    required this.onClear,
  });

  final Route route;
  final LogEntryEditResult? draft;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final dirAsync = ref.watch(imagesDirPathProvider);
    final entry = draft;

    return Opacity(
      opacity: route.isArchived ? 0.6 : 1.0,
      child: ListTile(
        onTap: onTap,
        leading: SizedBox(
          width: 48,
          height: 48,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: _Thumbnail(imagePath: route.imagePath, dirAsync: dirAsync),
          ),
        ),
        title: Text(route.name),
        subtitle: route.isArchived ? const ArchivedBadge() : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            VRatingBadge(vGrade: route.vGrade),
            if (entry != null) ...[
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${entry.sends} sends',
                    style: TextStyle(
                      color: scheme.tertiary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    '${entry.fails} fails',
                    style: TextStyle(
                      color: scheme.error,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close),
                tooltip: 'Remove from this visit',
                onPressed: onClear,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.imagePath, required this.dirAsync});

  final String? imagePath;
  final AsyncValue<String> dirAsync;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final path = imagePath;
    if (path == null) {
      return Container(
        color: scheme.surfaceContainerHigh,
        child: Icon(Icons.terrain, size: 20, color: scheme.onSurfaceVariant),
      );
    }
    return dirAsync.when(
      data: (dirPath) => Image.file(
        resolveImageFile(dirPath, path),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(color: scheme.surfaceContainerHigh),
      ),
      loading: () => Container(color: scheme.surfaceContainerHigh),
      error: (_, _) => Container(color: scheme.surfaceContainerHigh),
    );
  }
}
