import 'package:go_router/go_router.dart';

import '../../features/backup/presentation/backup_restore_screen.dart';
import '../../features/log_visit/presentation/log_visit_screen.dart';
import '../../features/membership/presentation/membership_screen.dart';
import '../../features/routes/presentation/route_detail_screen.dart';
import '../../features/routes/presentation/route_edit_screen.dart';
import '../../features/routes/presentation/routes_list_screen.dart';
import '../../features/visits/presentation/visit_detail_screen.dart';
import '../../features/visits/presentation/visits_list_screen.dart';
import 'adaptive_shell.dart';

final appRouter = GoRouter(
  initialLocation: '/log-visit',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return AdaptiveShell(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/log-visit',
              builder: (context, state) => const LogVisitScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/routes',
              builder: (context, state) => const RoutesListScreen(),
              routes: [
                GoRoute(
                  path: 'new',
                  builder: (context, state) => const RouteEditScreen(),
                ),
                GoRoute(
                  path: ':id',
                  builder: (context, state) => RouteDetailScreen(
                    routeId: int.parse(state.pathParameters['id']!),
                  ),
                  routes: [
                    GoRoute(
                      path: 'edit',
                      builder: (context, state) => RouteEditScreen(
                        routeId: int.parse(state.pathParameters['id']!),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/visits',
              builder: (context, state) => const VisitsListScreen(),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (context, state) => VisitDetailScreen(
                    visitId: int.parse(state.pathParameters['id']!),
                  ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/membership',
              builder: (context, state) => const MembershipScreen(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/backup',
      builder: (context, state) => const BackupRestoreScreen(),
    ),
  ],
);
