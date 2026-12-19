import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../screens/analytics/analytics_screen.dart';
import '../../screens/home/command_search_hub.dart';
import '../../screens/lists/saved_lists_screen.dart';
import '../../screens/map/world_map_screen.dart';
import '../../screens/results/live_results_screen.dart';
import '../../screens/settings/settings_screen.dart';
import '../../screens/shell/finder_shell.dart';
import '../../screens/splash_screen.dart';

GoRouter buildFinderRouter({String initialLocation = '/splash'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => FinderShell(
          location: state.uri.toString(),
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/home',
            pageBuilder: (context, state) => _fadePage(
              state,
              const CommandSearchHubScreen(),
            ),
          ),
          GoRoute(
            path: '/feed',
            pageBuilder: (context, state) => _fadePage(
              state,
              const LiveResultsScreen(),
            ),
          ),
          GoRoute(
            path: '/map',
            pageBuilder: (context, state) => _fadePage(
              state,
              const WorldMapScreen(),
            ),
          ),
          GoRoute(
            path: '/lists',
            pageBuilder: (context, state) => _fadePage(
              state,
              const SavedListsScreen(),
            ),
          ),
          GoRoute(
            path: '/analytics',
            pageBuilder: (context, state) => _fadePage(
              state,
              const AnalyticsScreen(),
            ),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) => _fadePage(
              state,
              const SettingsScreen(),
            ),
          ),
        ],
      ),
    ],
  );
}

CustomTransitionPage<void> _fadePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 220),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurveTween(curve: Curves.easeOutCubic).animate(animation),
        child: child,
      );
    },
  );
}
