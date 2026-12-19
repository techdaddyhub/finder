import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/finder_colors.dart';
import '../../core/widgets/finder_brand_logo.dart';
import '../../providers/finder_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const _activeEngines = [
    'Google Index',
    'Bing Search',
    'DuckDuckGo',
    'Yandex',
    'Yahoo',
    'Outlook / M365 MX',
    'WHOIS / RDAP',
    'Public Registries',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.finderColors;
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Appearance & Motion Card
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      key: const Key('theme_mode_switch'),
                      title: const Text('Night Slate (Dark Mode)'),
                      subtitle: Text(
                        settings.isDarkMode
                            ? 'Dark Mode (#0B141A / #00A884 Emerald)'
                            : 'Clean Daylight Light Mode (#F0F2F5 / #008069 Teal)',
                      ),
                      value: settings.isDarkMode,
                      onChanged: (_) => notifier.toggleDarkMode(),
                    ),
                    const Divider(),
                    SwitchListTile(
                      title: const Text('Reduced Motion Mode'),
                      subtitle: Text(
                        settings.reducedMotion
                            ? 'Reduced animations enabled'
                            : 'Full 60–120fps fluid animations enabled',
                      ),
                      value: settings.reducedMotion,
                      onChanged: (_) => notifier.toggleReducedMotion(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Discovery Coverage & Compliance Card (Read-only, zero API settings)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.verified_user_rounded,
                            color: colors.highlight,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Multi-Engine Verification & Compliance',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Finder automatically aggregates public business registries, search indexes, WHOIS/RDAP records, and MX mail verification with GDPR/CCPA source attribution and robots.txt compliance.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final engine in _activeEngines)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: colors.accent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: colors.accent.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 13,
                                    color: colors.highlight,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    engine,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // About Finder Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const FinderBrandLogo(size: 48, borderRadius: 13),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Finder v1.2.0',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Global B2B Lead Intelligence • Web, Android, Windows, macOS & Linux',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
