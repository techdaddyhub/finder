import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/motion/finder_motion.dart';
import '../../core/theme/finder_colors.dart';
import '../../core/theme/finder_theme.dart';
import '../../models/lead_dossier.dart';
import '../../providers/finder_providers.dart';
import 'lead_dossier_drawer.dart';

class LiveResultsScreen extends ConsumerStatefulWidget {
  const LiveResultsScreen({super.key});

  @override
  ConsumerState<LiveResultsScreen> createState() => _LiveResultsScreenState();
}

class _LiveResultsScreenState extends ConsumerState<LiveResultsScreen> {
  String _quickFilter = '';

  @override
  Widget build(BuildContext context) {
    final colors = context.finderColors;
    final feed = ref.watch(searchFeedProvider);
    final reducedMotion = ref.watch(settingsProvider).reducedMotion;
    final isSplitDesktop = MediaQuery.sizeOf(context).width >= 960;

    final visibleLeads = _quickFilter.trim().isEmpty
        ? feed.leads
        : feed.leads.where((l) {
            final q = _quickFilter.toLowerCase();
            return l.fullName.toLowerCase().contains(q) ||
                l.company.toLowerCase().contains(q) ||
                l.location.city.toLowerCase().contains(q) ||
                l.industryNiche.toLowerCase().contains(q);
          }).toList();

    final selectedLead = feed.selectedLead;

    final listPane = Column(
      children: [
        // Top Filter + List/Map Switch Bar
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: colors.surfaceElevated,
            border: Border(bottom: BorderSide(color: colors.border)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (v) => setState(() => _quickFilter = v),
                      decoration: const InputDecoration(
                        hintText: 'Filter results by name, city, company...',
                        prefixIcon: Icon(Icons.search_rounded, size: 18),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TactilePress(
                    reducedMotion: reducedMotion,
                    borderRadius: 12,
                    onTap: () => context.go('/map'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: colors.accent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colors.accent.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.public_rounded,
                              size: 16, color: colors.highlight),
                          const SizedBox(width: 5),
                          Text(
                            'Map',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: colors.highlight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      '${visibleLeads.length} verified leads',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FinderTheme.dataStyle(
                        context,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: colors.highlight,
                      ),
                    ),
                  ),
                  if (feed.isStreaming) ...[
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colors.highlight,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Live',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  const Spacer(),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () => ref
                        .read(searchFeedProvider.notifier)
                        .runSearch(const SearchFilters()),
                    icon: const Icon(Icons.refresh_rounded, size: 15),
                    label: const Text('Reset'),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Chat-List-Style Lead Rows or Shimmer Skeletons
        Expanded(
          child: feed.isStreaming && visibleLeads.isEmpty
              ? ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: 6,
                  itemBuilder: (_, _) =>
                      ShimmerLeadRow(reducedMotion: reducedMotion),
                )
              : visibleLeads.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 44,
                              color: colors.textSecondary,
                            ),
                            const SizedBox(height: 10),
                            const Text('No public leads matched your filters.'),
                            const SizedBox(height: 10),
                            FilledButton(
                              onPressed: () => ref
                                  .read(searchFeedProvider.notifier)
                                  .runSearch(const SearchFilters()),
                              child: const Text('Show All Verified Leads'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: visibleLeads.length,
                      separatorBuilder: (_, _) =>
                          const Divider(indent: 72, endIndent: 12),
                      itemBuilder: (context, index) {
                        final lead = visibleLeads[index];
                        final isSelected =
                            isSplitDesktop && selectedLead?.id == lead.id;

                        final row = _LeadChatRow(
                          lead: lead,
                          selected: isSelected,
                          reducedMotion: reducedMotion,
                          onTap: () {
                            ref
                                .read(searchFeedProvider.notifier)
                                .selectLead(lead.id);
                            if (!isSplitDesktop) {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => Scaffold(
                                    body: SafeArea(
                                      child: LeadDossierDrawer(
                                        lead: lead,
                                        showCloseButton: true,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }
                          },
                        );

                        if (reducedMotion) return row;
                        return row
                            .animate()
                            .fadeIn(
                              delay: (index.clamp(0, 8) * 35).ms,
                              duration: 240.ms,
                              curve: Curves.easeOutCubic,
                            )
                            .slideX(
                              begin: 0.04,
                              end: 0,
                              delay: (index.clamp(0, 8) * 35).ms,
                              duration: 240.ms,
                              curve: Curves.easeOutCubic,
                            );
                      },
                    ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Results Feed'),
        actions: [
          IconButton(
            tooltip: 'New Search',
            onPressed: () => context.go('/home'),
            icon: const Icon(Icons.manage_search_rounded),
          ),
        ],
      ),
      body: isSplitDesktop
          ? Row(
              children: [
                SizedBox(
                  width: 410,
                  child: Container(
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated,
                      border: Border(right: BorderSide(color: colors.border)),
                    ),
                    child: listPane,
                  ),
                ),
                Expanded(
                  child: selectedLead == null
                      ? const DossierPatternBackground(
                          child: Center(
                            child: Text('Select a lead to open full dossier'),
                          ),
                        )
                      : LeadDossierDrawer(lead: selectedLead),
                ),
              ],
            )
          : listPane,
    );
  }
}

class _LeadChatRow extends StatelessWidget {
  const _LeadChatRow({
    required this.lead,
    required this.selected,
    required this.reducedMotion,
    required this.onTap,
  });

  final LeadDossier lead;
  final bool selected;
  final bool reducedMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.finderColors;
    final primaryEmail = lead.primaryEmail;
    final socials = lead.socials.activeEntries.take(4).toList();

    return TactilePress(
      reducedMotion: reducedMotion,
      borderRadius: 0,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        color: selected
            ? colors.accent.withValues(alpha: 0.14)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Hero(
              tag: 'lead-avatar-${lead.id}',
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: colors.accent.withValues(alpha: 0.2),
                    child: Text(
                      lead.initials,
                      style: FinderTheme.metricStyle(
                        context,
                        fontSize: 15,
                        color: colors.highlight,
                      ),
                    ),
                  ),
                  if (lead.hasVerifiedTier1Email)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          color: FinderColors.darkHighlight,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colors.surfaceElevated,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          lead.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontSize: 15),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${lead.confidenceScore}%',
                        style: FinderTheme.dataStyle(
                          context,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: colors.highlight,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${lead.jobTitle} • ${lead.company}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      if (primaryEmail != null) ...[
                        EmeraldDoubleCheck(
                          verified: primaryEmail.mxVerified,
                          size: 15,
                          reducedMotion: reducedMotion,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            primaryEmail.address,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FinderTheme.dataStyle(
                              context,
                              fontSize: 12,
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.inputFill,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          lead.location.shortLabel,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                      for (final s in socials)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            s.label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: colors.highlight,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
