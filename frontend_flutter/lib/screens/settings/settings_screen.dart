import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/finder_colors.dart';
import '../../core/theme/finder_theme.dart';
import '../../providers/finder_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _backendCtrl;
  late final TextEditingController _proxyCtrl;
  late final TextEditingController _hunterCtrl;
  late final TextEditingController _apolloCtrl;
  late final TextEditingController _clearbitCtrl;
  late final TextEditingController _openCorpCtrl;

  @override
  void initState() {
    super.initState();
    final s = ref.read(settingsProvider);
    _backendCtrl = TextEditingController(text: s.backendUrl);
    _proxyCtrl = TextEditingController(text: s.proxyUrl);
    _hunterCtrl = TextEditingController(text: s.hunterApiKey);
    _apolloCtrl = TextEditingController(text: s.apolloApiKey);
    _clearbitCtrl = TextEditingController(text: s.clearbitApiKey);
    _openCorpCtrl = TextEditingController(text: s.openCorporatesApiKey);
  }

  @override
  void dispose() {
    _backendCtrl.dispose();
    _proxyCtrl.dispose();
    _hunterCtrl.dispose();
    _apolloCtrl.dispose();
    _clearbitCtrl.dispose();
    _openCorpCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProviderConfig() async {
    final current = ref.read(settingsProvider);
    await ref.read(settingsProvider.notifier).update(
          current.copyWith(
            backendUrl: _backendCtrl.text.trim(),
            proxyUrl: _proxyCtrl.text.trim(),
            hunterApiKey: _hunterCtrl.text.trim(),
            apolloApiKey: _apolloCtrl.text.trim(),
            clearbitApiKey: _clearbitCtrl.text.trim(),
            openCorporatesApiKey: _openCorpCtrl.text.trim(),
          ),
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Provider & compliance settings saved.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.finderColors;
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings & Providers')),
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
                      title: const Text('WhatsApp Night Slate (Dark Mode)'),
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

              // Compliance & Crawling Guardrails Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.verified_user_rounded,
                              color: colors.highlight, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Compliance, Rate Limits & Ethics Guardrail',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Finder strictly queries publicly accessible business registries, official APIs, and public contact pages with full GDPR/CCPA source attribution.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Enforce robots.txt Compliance'),
                        value: settings.respectRobotsTxt,
                        onChanged: (v) => notifier
                            .update(settings.copyWith(respectRobotsTxt: v)),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Enable Built-In Multi-Continent Demo Provider'),
                        value: settings.enableDemoProvider,
                        onChanged: (v) => notifier
                            .update(settings.copyWith(enableDemoProvider: v)),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Live Async DNS/MX Verification'),
                        subtitle: const Text(
                          'Perform real-time DNS MX lookups on discovered business domains.',
                        ),
                        value: settings.enableLiveDnsMx,
                        onChanged: (v) => notifier
                            .update(settings.copyWith(enableLiveDnsMx: v)),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Text('Per-Domain Rate Limit'),
                          const Spacer(),
                          Text(
                            '${settings.requestsPerMinute} req/min',
                            style: FinderTheme.dataStyle(
                              context,
                              color: colors.highlight,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: settings.requestsPerMinute.toDouble(),
                        min: 5,
                        max: 60,
                        divisions: 11,
                        onChanged: (v) => notifier.update(
                          settings.copyWith(requestsPerMinute: v.round()),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Pluggable API Providers Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Backend & Pluggable API Providers',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _backendCtrl,
                        decoration: const InputDecoration(
                          labelText: 'FastAPI Backend URL',
                          hintText: 'http://localhost:8000',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _proxyCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Optional Outbound HTTP Proxy',
                          hintText: 'http://proxy.company.com:8080',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _hunterCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Hunter.io API Key (Optional)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _apolloCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Apollo.io API Key (Optional)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _clearbitCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Clearbit API Key (Optional)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _openCorpCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'OpenCorporates API Key (Optional)',
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _saveProviderConfig,
                        icon: const Icon(Icons.save_outlined),
                        label: const Text('Save & Sync with Backend'),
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
