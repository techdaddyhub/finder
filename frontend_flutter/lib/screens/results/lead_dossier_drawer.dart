import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/motion/finder_motion.dart';
import '../../core/theme/finder_colors.dart';
import '../../core/theme/finder_theme.dart';
import '../../models/lead_dossier.dart';
import '../../providers/finder_providers.dart';
import '../../services/export_service.dart';

/// Full Lead Dossier Drawer with subtle WhatsApp-like patterned canvas backdrop,
/// Hero avatar header, bubble-styled contact info blocks, and GDPR/CCPA attribution.
class LeadDossierDrawer extends ConsumerWidget {
  const LeadDossierDrawer({
    super.key,
    required this.lead,
    this.showCloseButton = false,
  });

  final LeadDossier lead;
  final bool showCloseButton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.finderColors;
    final reducedMotion = ref.watch(settingsProvider).reducedMotion;
    final savedLists = ref.watch(savedListsProvider);

    return DossierPatternBackground(
      child: Column(
        children: [
          // Top Dossier Header Bar (WhatsApp chat header style)
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              border: Border(bottom: BorderSide(color: colors.border)),
            ),
            child: Row(
              children: [
                if (showCloseButton)
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                Builder(
                  builder: (context) {
                    final avatarWidget = Stack(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: colors.accent.withValues(alpha: 0.2),
                          child: Text(
                            lead.initials,
                            style: FinderTheme.metricStyle(
                              context,
                              fontSize: 17,
                              color: colors.highlight,
                            ),
                          ),
                        ),
                        if (lead.hasVerifiedTier1Email)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 14,
                              height: 14,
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
                    );
                    if (!showCloseButton) return avatarWidget;
                    return Hero(
                      tag: 'lead-avatar-${lead.id}',
                      child: avatarWidget,
                    );
                  },
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lead.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontSize: 17),
                      ),
                      Text(
                        '${lead.jobTitle} • ${lead.company}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: colors.accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colors.accent.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${lead.confidenceScore}%',
                        style: FinderTheme.metricStyle(
                          context,
                          fontSize: 14,
                          color: colors.highlight,
                        ),
                      ),
                      Text(
                        'MATCH',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Scrollable Bubble-Styled Dossier Body
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Action Strip: Save to List + Export vCard
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () =>
                          _showSaveToListSheet(context, ref, savedLists),
                      icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                      label: const Text('Save to List'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final res = await FinderExportService.exportToDevice(
                          format: 'vcf',
                          leads: [lead],
                          listName: lead.fullName,
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(res.summary)),
                          );
                        }
                      },
                      icon: const Icon(Icons.contact_page_outlined, size: 18),
                      label: const Text('Export vCard (.vcf)'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Bubble 1: Professional Summary & Skills
                _DossierBubble(
                  title: 'Professional Profile',
                  icon: Icons.badge_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lead.headline,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _TagPill(
                            label: lead.industryNiche,
                            highlighted: true,
                          ),
                          ...lead.skills.map((s) => _TagPill(label: s)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Bubble 2: Verified Contact Channels (WhatsApp Highlighted Bubble)
                _DossierBubble(
                  title: 'Verified Contact Channels',
                  icon: Icons.mark_email_read_outlined,
                  highlighted: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final email in lead.emails) ...[
                        Row(
                          children: [
                            EmeraldDoubleCheck(
                              verified: email.mxVerified,
                              size: 17,
                              reducedMotion: reducedMotion,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    email.address,
                                    style: FinderTheme.dataStyle(
                                      context,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      _TierBadge(tier: email.tier),
                                      Text(
                                        email.mxVerified
                                            ? 'MX Verified'
                                            : 'Syntax Checked',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(fontSize: 11),
                                      ),
                                      if (lead.mailProvider != null &&
                                          lead.mailProvider!.isNotEmpty)
                                        Text(
                                          '• ${lead.mailProvider!}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                fontSize: 11,
                                                color: colors.highlight,
                                              ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            CopyMorphButton(
                              value: email.address,
                              compact: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      for (final phone in lead.phones)
                        Row(
                          children: [
                            Icon(
                              Icons.phone_in_talk_rounded,
                              size: 16,
                              color: colors.highlight,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${phone.display} (${phone.e164})',
                                style: FinderTheme.dataStyle(context),
                              ),
                            ),
                            CopyMorphButton(value: phone.e164, compact: true),
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Bubble 3: Present Location, Office & Coordinates
                _DossierBubble(
                  title: 'Present Location & Office',
                  icon: Icons.location_on_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${lead.location.flagEmoji} ${lead.location.city}${lead.location.stateRegion != null ? ', ${lead.location.stateRegion}' : ''}, ${lead.location.country}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (lead.location.officeAddress != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          lead.location.officeAddress!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        children: [
                          Text(
                            'GPS: ${lead.location.lat.toStringAsFixed(4)}, ${lead.location.lng.toStringAsFixed(4)}',
                            style: FinderTheme.dataStyle(
                              context,
                              fontSize: 12,
                              color: colors.textSecondary,
                            ),
                          ),
                          Text(
                            'TZ: ${lead.location.timezone}',
                            style: FinderTheme.dataStyle(
                              context,
                              fontSize: 12,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Bubble 4: Public Social Media & Messaging Accounts
                _DossierBubble(
                  title: 'Public Social & Messaging Accounts',
                  icon: Icons.hub_outlined,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final maxValWidth =
                          (constraints.maxWidth - 135).clamp(90.0, 180.0);
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: lead.socials.activeEntries.map((entry) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: colors.inputFill,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: colors.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  entry.label,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                    color: colors.highlight,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                ConstrainedBox(
                                  constraints:
                                      BoxConstraints(maxWidth: maxValWidth),
                                  child: Text(
                                    entry.value.replaceFirst(
                                      RegExp(r'^https?://(www\.)?'),
                                      '',
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: FinderTheme.dataStyle(
                                      context,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                CopyMorphButton(
                                  value: entry.value,
                                  compact: true,
                                ),
                                if (!entry.isCopyOnly &&
                                    entry.value.startsWith('http')) ...[
                                  const SizedBox(width: 4),
                                  InkWell(
                                    onTap: () async {
                                      final uri = Uri.tryParse(entry.value);
                                      if (uri != null) {
                                        await launchUrl(
                                          uri,
                                          mode: LaunchMode.externalApplication,
                                        );
                                      }
                                    },
                                    child: Icon(
                                      Icons.open_in_new_rounded,
                                      size: 15,
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),

                // Bubble 5: Compliance & GDPR/CCPA Public Source Attribution
                _DossierBubble(
                  title: 'Source Attribution & Compliance',
                  icon: Icons.verified_user_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: lead.attributions.map((attr) {
                      final ts = DateFormat('yyyy-MM-dd HH:mm').format(
                        attr.discoveredAt.toLocal(),
                      );
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            attr.sourceName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            attr.sourceUrl,
                            style: FinderTheme.dataStyle(
                              context,
                              fontSize: 12,
                              color: colors.highlight,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${attr.complianceBasis} • Discovered $ts',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(fontSize: 11),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showSaveToListSheet(
    BuildContext context,
    WidgetRef ref,
    List<SavedCampaignList> lists,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.finderColors.surfaceElevated,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Save ${lead.fullName} to Campaign List',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              for (final list in lists)
                ListTile(
                  leading: Icon(
                    Icons.folder_rounded,
                    color: context.finderColors.highlight,
                  ),
                  title: Text(list.name),
                  subtitle: Text('${list.leads.length} lead(s)'),
                  onTap: () async {
                    await ref
                        .read(savedListsProvider.notifier)
                        .saveLeadToList(list.id, lead);
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Saved to "${list.name}"'),
                        ),
                      );
                    }
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DossierBubble extends StatelessWidget {
  const _DossierBubble({
    required this.title,
    required this.icon,
    required this.child,
    this.highlighted = false,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = context.finderColors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: highlighted ? colors.bubbleHighlight : colors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlighted
              ? colors.accent.withValues(alpha: 0.55)
              : colors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: colors.highlight),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: colors.highlight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill({required this.label, this.highlighted = false});

  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = context.finderColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: highlighted
            ? colors.accent.withValues(alpha: 0.18)
            : colors.inputFill,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: highlighted ? colors.accent : colors.border,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
          color: highlighted ? colors.highlight : colors.textPrimary,
        ),
      ),
    );
  }
}

class _TierBadge extends StatelessWidget {
  const _TierBadge({required this.tier});

  final String tier;

  @override
  Widget build(BuildContext context) {
    final color = tier.startsWith('Tier 1')
        ? FinderColors.tier1Emerald
        : tier.startsWith('Tier 2')
            ? FinderColors.tier2Amber
            : FinderColors.tier3Slate;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        tier,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
