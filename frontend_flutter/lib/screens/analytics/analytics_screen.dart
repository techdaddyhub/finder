import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/finder_colors.dart';
import '../../core/theme/finder_theme.dart';
import '../../providers/finder_providers.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.finderColors;
    final analytics = ref.watch(analyticsProvider);
    final reducedMotion = ref.watch(settingsProvider).reducedMotion;

    final sortedCountries = analytics.countryBreakdown.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final sortedSocials = analytics.socialCoverage.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxCountry =
        sortedCountries.isEmpty ? 1 : sortedCountries.first.value;
    final maxSocial =
        analytics.totalLeadsIndexed > 0 ? analytics.totalLeadsIndexed : 1;

    return Scaffold(
      appBar: AppBar(title: const Text('Enrichment Analytics')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 900
                  ? 4
                  : constraints.maxWidth >= 520
                      ? 2
                      : 2;
              final cardWidth =
                  ((constraints.maxWidth - (cols - 1) * 12) / cols)
                      .clamp(140.0, 280.0);
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _MetricCard(
                    width: cardWidth,
                    label: 'Queries Executed',
                    value: '${analytics.queriesExecuted}',
                    icon: Icons.bolt_rounded,
                    accent: colors.highlight,
                  ),
                  _MetricCard(
                    width: cardWidth,
                    label: 'Verified Leads',
                    value: '${analytics.totalLeadsIndexed}',
                    icon: Icons.groups_rounded,
                    accent: colors.accent,
                  ),
                  _MetricCard(
                    width: cardWidth,
                    label: 'MX Verification',
                    value: '${analytics.verifiedEmailRate}%',
                    icon: Icons.done_all_rounded,
                    accent: FinderColors.darkHighlight,
                  ),
                  _MetricCard(
                    width: cardWidth,
                    label: 'Countries Covered',
                    value: '${analytics.countryBreakdown.length}',
                    icon: Icons.public_rounded,
                    accent: FinderColors.tier2Amber,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),

          // Country Breakdown Animated Bar Chart
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Country Breakdown',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 14),
                  ...sortedCountries.take(8).map(
                        (entry) => _AnimatedBarRow(
                          label: entry.key,
                          count: entry.value,
                          fraction: entry.value / maxCountry,
                          barColor: colors.accent,
                          reducedMotion: reducedMotion,
                        ),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Social Platform Coverage Animated Chart
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Public Social & Messaging Coverage',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 14),
                  ...sortedSocials.map(
                        (entry) => _AnimatedBarRow(
                          label: entry.key,
                          count: entry.value,
                          fraction: entry.value / maxSocial,
                          barColor: FinderColors.darkHighlight,
                          reducedMotion: reducedMotion,
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final double width;
  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: accent, size: 22),
              const SizedBox(height: 10),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FinderTheme.metricStyle(
                  context,
                  fontSize: 24,
                  color: accent,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedBarRow extends StatelessWidget {
  const _AnimatedBarRow({
    required this.label,
    required this.count,
    required this.fraction,
    required this.barColor,
    required this.reducedMotion,
  });

  final String label;
  final int count;
  final double fraction;
  final Color barColor;
  final bool reducedMotion;

  @override
  Widget build(BuildContext context) {
    final colors = context.finderColors;
    final bar = FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: fraction.clamp(0.05, 1.0),
      child: Container(
        height: 10,
        decoration: BoxDecoration(
          color: barColor,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
          Expanded(
            child: Container(
              height: 10,
              decoration: BoxDecoration(
                color: colors.inputFill,
                borderRadius: BorderRadius.circular(6),
              ),
              child: reducedMotion
                  ? bar
                  : bar.animate().scaleX(
                        begin: 0.0,
                        end: 1.0,
                        alignment: Alignment.centerLeft,
                        duration: 420.ms,
                        curve: Curves.easeOutCubic,
                      ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 44,
            child: Text(
              '$count',
              textAlign: TextAlign.right,
              style: FinderTheme.dataStyle(
                context,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: colors.highlight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
