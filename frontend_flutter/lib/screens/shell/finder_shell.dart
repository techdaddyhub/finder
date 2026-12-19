import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/motion/finder_motion.dart';
import '../../core/theme/finder_colors.dart';
import '../../core/theme/finder_theme.dart';
import '../../providers/finder_providers.dart';

class _NavDestination {
  const _NavDestination({
    required this.path,
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String path;
  final String label;
  final IconData icon;
  final IconData activeIcon;
}

const _destinations = [
  _NavDestination(
    path: '/home',
    label: 'Search',
    icon: Icons.search_rounded,
    activeIcon: Icons.manage_search_rounded,
  ),
  _NavDestination(
    path: '/feed',
    label: 'Feed',
    icon: Icons.chat_bubble_outline_rounded,
    activeIcon: Icons.forum_rounded,
  ),
  _NavDestination(
    path: '/map',
    label: 'Map',
    icon: Icons.public_outlined,
    activeIcon: Icons.public_rounded,
  ),
  _NavDestination(
    path: '/lists',
    label: 'Lists',
    icon: Icons.folder_outlined,
    activeIcon: Icons.folder_rounded,
  ),
  _NavDestination(
    path: '/analytics',
    label: 'Stats',
    icon: Icons.bar_chart_outlined,
    activeIcon: Icons.bar_chart_rounded,
  ),
  _NavDestination(
    path: '/settings',
    label: 'Settings',
    icon: Icons.tune_outlined,
    activeIcon: Icons.tune_rounded,
  ),
];

class FinderShell extends ConsumerWidget {
  const FinderShell({
    super.key,
    required this.location,
    required this.child,
  });

  final String location;
  final Widget child;

  int get _selectedIndex {
    final idx = _destinations.indexWhere((d) => location.startsWith(d.path));
    return idx == -1 ? 0 : idx;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 900;
    final colors = context.finderColors;
    final settings = ref.watch(settingsProvider);
    final feed = ref.watch(searchFeedProvider);

    if (isDesktop) {
      return Scaffold(
        body: Row(
          children: [
            Container(
              width: 236,
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                border: Border(right: BorderSide(color: colors.border)),
              ),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 18, 16, 14),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(11),
                              gradient: const LinearGradient(
                                colors: [
                                  FinderColors.darkHighlight,
                                  FinderColors.darkAccent,
                                ],
                              ),
                            ),
                            child: const Icon(
                              Icons.radar_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Finder',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontSize: 18),
                                ),
                                Text(
                                  'Public B2B Radar',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        itemCount: _destinations.length,
                        itemBuilder: (context, index) {
                          final item = _destinations[index];
                          final selected = index == _selectedIndex;
                          final badge = index == 1 && feed.leads.isNotEmpty
                              ? '${feed.leads.length}'
                              : null;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: TactilePress(
                              reducedMotion: settings.reducedMotion,
                              borderRadius: 12,
                              onTap: () => context.go(item.path),
                              child: AnimatedContainer(
                                duration: Duration(
                                  milliseconds: settings.reducedMotion ? 0 : 200,
                                ),
                                curve: Curves.easeOutCubic,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? colors.accent.withValues(alpha: 0.16)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: selected
                                        ? colors.accent.withValues(alpha: 0.45)
                                        : Colors.transparent,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    AnimatedContainer(
                                      duration: const Duration(milliseconds: 200),
                                      width: 3,
                                      height: selected ? 18 : 0,
                                      margin: const EdgeInsets.only(right: 10),
                                      decoration: BoxDecoration(
                                        color: FinderColors.darkHighlight,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                    Icon(
                                      selected ? item.activeIcon : item.icon,
                                      size: 20,
                                      color: selected
                                          ? colors.highlight
                                          : colors.textSecondary,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        item.label,
                                        style: TextStyle(
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: selected
                                              ? colors.textPrimary
                                              : colors.textSecondary,
                                        ),
                                      ),
                                    ),
                                    if (badge != null)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colors.accent,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          badge,
                                          style: FinderTheme.dataStyle(
                                            context,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            size: 16,
                            color: colors.highlight,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Public-Only GDPR/CCPA',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontSize: 11),
                            ),
                          ),
                          IconButton(
                            tooltip: settings.isDarkMode
                                ? 'Switch to Clean Light'
                                : 'Switch to Night Slate',
                            onPressed: () =>
                                ref.read(settingsProvider.notifier).toggleDarkMode(),
                            icon: Icon(
                              settings.isDarkMode
                                  ? Icons.light_mode_outlined
                                  : Icons.dark_mode_outlined,
                              size: 19,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(child: child),
          ],
        ),
      );
    }

    return Scaffold(
      body: child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: colors.surfaceElevated,
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(
              children: List.generate(_destinations.length, (index) {
                final item = _destinations[index];
                final selected = index == _selectedIndex;
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => context.go(item.path),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: Duration(
                            milliseconds: settings.reducedMotion ? 0 : 220,
                          ),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? colors.accent.withValues(alpha: 0.2)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(
                            selected ? item.activeIcon : item.icon,
                            size: 20,
                            color: selected
                                ? colors.highlight
                                : colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected
                                ? colors.textPrimary
                                : colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
