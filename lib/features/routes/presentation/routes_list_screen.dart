import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/backup_settings_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../application/routes_providers.dart';
import 'widgets/route_card.dart';

enum _RouteFilter { active, archived, all }

class RoutesListScreen extends ConsumerStatefulWidget {
  const RoutesListScreen({super.key});

  @override
  ConsumerState<RoutesListScreen> createState() => _RoutesListScreenState();
}

class _RoutesListScreenState extends ConsumerState<RoutesListScreen> {
  _RouteFilter _filter = _RouteFilter.active;

  @override
  Widget build(BuildContext context) {
    final routesAsync = ref.watch(routesListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Routes'),
        actions: const [BackupSettingsButton()],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Active'),
                  selected: _filter == _RouteFilter.active,
                  onSelected: (_) =>
                      setState(() => _filter = _RouteFilter.active),
                ),
                ChoiceChip(
                  label: const Text('Archived'),
                  selected: _filter == _RouteFilter.archived,
                  onSelected: (_) =>
                      setState(() => _filter = _RouteFilter.archived),
                ),
                ChoiceChip(
                  label: const Text('All'),
                  selected: _filter == _RouteFilter.all,
                  onSelected: (_) => setState(() => _filter = _RouteFilter.all),
                ),
              ],
            ),
          ),
          Expanded(
            child: routesAsync.when(
              data: (routes) {
                final filtered = switch (_filter) {
                  _RouteFilter.active => routes.where((r) => !r.isArchived),
                  _RouteFilter.archived => routes.where((r) => r.isArchived),
                  _RouteFilter.all => routes,
                }.toList();

                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.terrain,
                    message: _filter == _RouteFilter.active
                        ? 'No active routes yet. Add one to get started.'
                        : 'No routes here.',
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 220,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.8,
                      ),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final route = filtered[index];
                    return RouteCard(
                      route: route,
                      onTap: () => context.push('/routes/${route.id}'),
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
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/routes/new'),
        tooltip: 'Add route',
        child: const Icon(Icons.add),
      ),
    );
  }
}
