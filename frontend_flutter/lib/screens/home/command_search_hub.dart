import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/motion/finder_motion.dart';
import '../../core/theme/finder_colors.dart';
import '../../core/widgets/finder_brand_logo.dart';
import '../../models/lead_dossier.dart';
import '../../providers/finder_providers.dart';

class CommandSearchHubScreen extends ConsumerStatefulWidget {
  const CommandSearchHubScreen({super.key});

  @override
  ConsumerState<CommandSearchHubScreen> createState() =>
      _CommandSearchHubScreenState();
}

class _CommandSearchHubScreenState
    extends ConsumerState<CommandSearchHubScreen> {
  final _queryCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _skillsCtrl = TextEditingController();
  final _companyCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _tldCtrl = TextEditingController();
  final _publicUrlCtrl = TextEditingController();
  final _searchFocus = FocusNode();

  bool _searchFocused = false;
  bool _showAdvanced = false;
  bool _deepDiscovery = false;
  final Set<String> _selectedPlatforms = {};

  static const _socialPlatforms = [
    ('linkedin', 'LinkedIn'),
    ('facebook', 'Facebook'),
    ('instagram', 'Instagram'),
    ('wechat', 'WeChat'),
    ('tiktok', 'TikTok'),
    ('x_twitter', 'X'),
    ('discord', 'Discord'),
  ];

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(() {
      if (mounted) setState(() => _searchFocused = _searchFocus.hasFocus);
    });
  }

  @override
  void dispose() {
    _queryCtrl.dispose();
    _nameCtrl.dispose();
    _titleCtrl.dispose();
    _skillsCtrl.dispose();
    _companyCtrl.dispose();
    _locationCtrl.dispose();
    _tldCtrl.dispose();
    _publicUrlCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _executeSearch({String? presetId, bool goToMap = false}) async {
    final filters = SearchFilters(
      query: _queryCtrl.text,
      fullName: _nameCtrl.text,
      jobTitle: _titleCtrl.text,
      skills: _skillsCtrl.text,
      company: _companyCtrl.text,
      location: _locationCtrl.text,
      tld: _tldCtrl.text,
      socialPlatforms: _selectedPlatforms.toList(),
      deepDiscovery: _deepDiscovery,
      presetId: presetId,
      publicUrlToEnrich: _publicUrlCtrl.text,
    );
    await ref.read(searchFeedProvider.notifier).runSearch(filters);
    if (mounted) {
      context.go(goToMap ? '/map' : '/feed');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.finderColors;
    final settings = ref.watch(settingsProvider);
    final feed = ref.watch(searchFeedProvider);
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 1120
        ? 3
        : width >= 680
            ? 2
            : 1;

    final isCompact = width < 480;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FinderBrandLogo(size: 30, borderRadius: 8),
            SizedBox(width: 10),
            Flexible(
              child: Text(
                'Finder',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () => _executeSearch(goToMap: true),
            icon: Icon(Icons.public_rounded, size: 18, color: colors.highlight),
            label: Text(
              isCompact ? 'Radar' : 'World Radar',
              style: TextStyle(color: colors.highlight),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              isCompact ? 14 : 18,
              16,
              isCompact ? 14 : 18,
              32,
            ),
            children: [
              // Hero Command Header
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colors.accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: colors.accent.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified_user_rounded,
                          size: 14,
                          color: colors.highlight,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            isCompact
                                ? 'Multi-Engine • MX & WHOIS Verified • 100+ Leads'
                                : 'Google, Bing, DDG, Yandex, Yahoo, Outlook & WHOIS • 100+ Verified Leads',
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: colors.highlight,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Find verified global B2B decision-makers',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                          fontSize: width < 520 ? 24 : 31,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Search by role, skill, company, niche, present location, TLD, or social channel.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 13.5,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Centered Omnibox Search Bar with glowing #00A884 focus border
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _searchFocused ? colors.accent : colors.border,
                    width: _searchFocused ? 2.0 : 1.1,
                  ),
                  boxShadow: _searchFocused
                      ? [
                          BoxShadow(
                            color: colors.accent.withValues(alpha: 0.26),
                            blurRadius: 22,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 10),
                    Icon(
                      Icons.search_rounded,
                      color: _searchFocused
                          ? colors.highlight
                          : colors.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        key: const Key('finder_omnibox_input'),
                        controller: _queryCtrl,
                        focusNode: _searchFocus,
                        onSubmitted: (_) => _executeSearch(),
                        decoration: InputDecoration(
                          hintText: isCompact
                              ? 'Role, company, city, or niche...'
                              : 'e.g. "Export Director Bordeaux", "VP Freight Rotterdam", "Web3 Dubai"...',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                        ),
                      ),
                    ),
                    TactilePress(
                      reducedMotion: settings.reducedMotion,
                      borderRadius: 12,
                      onTap: () => _executeSearch(),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isCompact ? 12 : 18,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              FinderColors.darkAccent,
                              FinderColors.darkHighlight,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.bolt_rounded,
                              color: Colors.white,
                              size: 17,
                            ),
                            if (!isCompact) ...[
                              const SizedBox(width: 6),
                              const Text(
                                'Search',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ] else ...[
                              const SizedBox(width: 3),
                              const Text(
                                'Go',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Search Mode & Filter Controls Bar
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(
                        value: false,
                        icon: const Icon(Icons.flash_on_rounded, size: 15),
                        label: Text(isCompact ? 'Quick' : 'Quick Lookup'),
                      ),
                      ButtonSegment(
                        value: true,
                        icon: const Icon(Icons.travel_explore_rounded, size: 15),
                        label: Text(isCompact ? 'Deep' : 'Deep Discovery'),
                      ),
                    ],
                    selected: {_deepDiscovery},
                    onSelectionChanged: (s) =>
                        setState(() => _deepDiscovery = s.first),
                  ),
                  FilterChip(
                    avatar: Icon(
                      _showAdvanced
                          ? Icons.expand_less_rounded
                          : Icons.tune_rounded,
                      size: 16,
                    ),
                    label: Text(
                      _showAdvanced
                          ? 'Hide Filters'
                          : (isCompact ? 'Filters' : 'Multi-Facet Builder'),
                    ),
                    selected: _showAdvanced,
                    onSelected: (v) => setState(() => _showAdvanced = v),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Social Platform Filter Pills
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Text(
                      'Social Filter: ',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(width: 6),
                    for (final p in _socialPlatforms)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(p.$2),
                          selected: _selectedPlatforms.contains(p.$1),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedPlatforms.add(p.$1);
                              } else {
                                _selectedPlatforms.remove(p.$1);
                              }
                            });
                          },
                        ),
                      ),
                  ],
                ),
              ),

              // Expandable Multi-Facet Search Builder
              AnimatedCrossFade(
                duration: Duration(
                  milliseconds: settings.reducedMotion ? 0 : 240,
                ),
                crossFadeState: _showAdvanced
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                firstChild: const SizedBox.shrink(),
                secondChild: Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Advanced Multi-Facet Filters',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final fullWidth = constraints.maxWidth < 500;
                              final halfWidth = fullWidth
                                  ? constraints.maxWidth
                                  : ((constraints.maxWidth - 12) / 2)
                                      .clamp(200.0, 320.0);
                              final wideWidth = fullWidth
                                  ? constraints.maxWidth
                                  : constraints.maxWidth.clamp(220.0, 520.0);
                              return Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  _FacetField(
                                    controller: _nameCtrl,
                                    label: 'Full Name',
                                    hint: 'e.g. Camille Laurent',
                                    icon: Icons.person_outline_rounded,
                                    width: halfWidth,
                                  ),
                                  _FacetField(
                                    controller: _titleCtrl,
                                    label: 'Job Title / Profession',
                                    hint: 'e.g. CMO, Export Director',
                                    icon: Icons.work_outline_rounded,
                                    width: halfWidth,
                                  ),
                                  _FacetField(
                                    controller: _skillsCtrl,
                                    label: 'Skill(s) (comma-separated)',
                                    hint: 'e.g. Cold-Chain, Shopify Plus',
                                    icon: Icons.auto_awesome_outlined,
                                    width: halfWidth,
                                  ),
                                  _FacetField(
                                    controller: _companyCtrl,
                                    label: 'Company / Office',
                                    hint: 'e.g. EuroPort, Valmont',
                                    icon: Icons.business_outlined,
                                    width: halfWidth,
                                  ),
                                  _FacetField(
                                    controller: _locationCtrl,
                                    label: 'Location (City/State/Country)',
                                    hint: 'e.g. Lagos, London, Bordeaux',
                                    icon: Icons.location_on_outlined,
                                    width: halfWidth,
                                  ),
                                  _FacetField(
                                    controller: _tldCtrl,
                                    label: 'Domain TLD',
                                    hint: 'e.g. .com, .co.uk, .ng, .fr',
                                    icon: Icons.language_rounded,
                                    width: halfWidth,
                                  ),
                                  _FacetField(
                                    controller: _publicUrlCtrl,
                                    label: 'Public Contact Page URL (Optional)',
                                    hint: 'https://company.com/contact',
                                    icon: Icons.link_rounded,
                                    width: wideWidth,
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              if (feed.recentHistory.isNotEmpty) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Recent:',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    ...feed.recentHistory.take(5).map(
                          (item) => ActionChip(
                            avatar: const Icon(Icons.history_rounded, size: 14),
                            label: Text(item),
                            onPressed: () {
                              _queryCtrl.text = item;
                              _executeSearch();
                            },
                          ),
                        ),
                  ],
                ),
              ],

              const SizedBox(height: 24),

              // 1-Click Industry Presets Grid
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '1-Click Industry Presets',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: colors.inputFill,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${kDefaultIndustryPresets.length} templates • 100+ leads each',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: isCompact ? 128 : 124,
                ),
                itemCount: kDefaultIndustryPresets.length,
                itemBuilder: (context, index) {
                  final preset = kDefaultIndustryPresets[index];
                  final card = TactilePress(
                    reducedMotion: settings.reducedMotion,
                    borderRadius: 16,
                    onTap: () => _executeSearch(presetId: preset.id),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: colors.accent.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  _presetIcon(preset.icon),
                                  color: colors.highlight,
                                  size: 19,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  preset.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontSize: 14.5),
                                ),
                              ),
                              Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 13,
                                color: colors.textSecondary,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            preset.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  );

                  if (settings.reducedMotion) return card;
                  return card
                      .animate()
                      .fadeIn(delay: (index * 35).ms, duration: 240.ms)
                      .slideY(
                        begin: 0.08,
                        end: 0,
                        delay: (index * 35).ms,
                        duration: 240.ms,
                        curve: Curves.easeOutCubic,
                      );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _presetIcon(String key) {
    switch (key) {
      case 'local_shipping':
        return Icons.local_shipping_outlined;
      case 'campaign':
        return Icons.campaign_outlined;
      case 'wine_bar':
        return Icons.wine_bar_outlined;
      case 'precision_manufacturing':
        return Icons.precision_manufacturing_outlined;
      case 'storefront':
        return Icons.storefront_outlined;
      case 'shopping_bag':
        return Icons.shopping_bag_outlined;
      case 'trending_up':
        return Icons.trending_up_rounded;
      case 'account_balance':
        return Icons.account_balance_outlined;
      case 'currency_bitcoin':
        return Icons.currency_bitcoin_rounded;
      default:
        return Icons.business_center_outlined;
    }
  }
}

class _FacetField extends StatelessWidget {
  const _FacetField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    required this.width,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, size: 18),
          isDense: true,
        ),
      ),
    );
  }
}
