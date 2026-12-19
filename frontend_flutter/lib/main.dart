import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/router/app_router.dart';
import 'core/theme/finder_theme.dart';
import 'providers/finder_providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: FinderApp()));
}

class FinderApp extends ConsumerStatefulWidget {
  const FinderApp({super.key, this.initialLocation = '/splash'});

  final String initialLocation;

  @override
  ConsumerState<FinderApp> createState() => _FinderAppState();
}

class _FinderAppState extends ConsumerState<FinderApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = buildFinderRouter(initialLocation: widget.initialLocation);
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);

    return MaterialApp.router(
      title: 'Finder — B2B Lead Intelligence',
      debugShowCheckedModeBanner: false,
      themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      darkTheme: FinderTheme.buildDarkTheme(),
      theme: FinderTheme.buildLightTheme(),
      routerConfig: _router,
    );
  }
}
