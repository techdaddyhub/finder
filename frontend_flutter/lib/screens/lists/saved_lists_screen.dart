import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/motion/finder_motion.dart';
import '../../core/theme/finder_colors.dart';
import '../../core/theme/finder_theme.dart';
import '../../models/lead_dossier.dart';
import '../../providers/finder_providers.dart';
import '../../services/export_service.dart';
import '../results/lead_dossier_drawer.dart';

class SavedListsScreen extends ConsumerStatefulWidget {
  const SavedListsScreen({super.key});

  @override
  ConsumerState<SavedListsScreen> createState() => _SavedListsScreenState();
}

class _SavedListsScreenState extends ConsumerState<SavedListsScreen> {
  String _selectedListId = '';
  String _filterQuery = '';

  Future<void> _export(SavedCampaignList list, String format) async {
    final result = await FinderExportService.exportToDevice(
      format: format,
      leads: list.leads,
      listName: list.name,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.summary)),
      );
    }
  }

  void _showCreateListDialog() {
    final nameCtrl = TextEditingController();
    final tagsCtrl = TextEditingController(text: 'Outbound, Q4');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Campaign Folder'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Campaign List Name',
                hintText: 'e.g. APAC Bottling & Packaging Directors',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: tagsCtrl,
              decoration: const InputDecoration(
                labelText: 'Tags (comma-separated)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              final tags = tagsCtrl.text
                  .split(',')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
              await ref
                  .read(savedListsProvider.notifier)
                  .createList(nameCtrl.text, tags);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.finderColors;
    final lists = ref.watch(savedListsProvider);
    final activeList = lists.isEmpty
        ? null
        : lists.where((l) => l.id == _selectedListId).firstOrNull ?? lists.first;

    final filteredLeads = (activeList?.leads ?? const <LeadDossier>[])
        .where((l) {
      if (_filterQuery.trim().isEmpty) return true;
      final q = _filterQuery.toLowerCase();
      return l.fullName.toLowerCase().contains(q) ||
          l.company.toLowerCase().contains(q) ||
          l.location.country.toLowerCase().contains(q);
    }).toList();

    final isCompact = MediaQuery.sizeOf(context).width < 480;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isCompact ? 'Saved Lists' : 'Saved Lists & CRM Workspace',
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          FilledButton.icon(
            onPressed: _showCreateListDialog,
            icon: const Icon(Icons.create_new_folder_outlined, size: 17),
            label: Text(isCompact ? 'New' : 'New Folder'),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Campaign Folder Selector Strip
          SizedBox(
            height: 108,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: lists.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final item = lists[index];
                final selected = activeList?.id == item.id;
                return TactilePress(
                  borderRadius: 16,
                  onTap: () => setState(() => _selectedListId = item.id),
                  child: Container(
                    width: 240,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: selected
                          ? colors.accent.withValues(alpha: 0.16)
                          : colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected ? colors.accent : colors.border,
                        width: selected ? 1.6 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.folder_rounded,
                                color: colors.highlight, size: 19),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          '${item.leads.length} verified contacts',
                          style: FinderTheme.dataStyle(
                            context,
                            fontSize: 12,
                            color: colors.highlight,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.tags.map((t) => '#$t').join('  '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          if (activeList != null) ...[
            // Multi-filter + Bulk CRM Export Bar
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            onChanged: (v) => setState(() => _filterQuery = v),
                            decoration: const InputDecoration(
                              hintText: 'Filter saved campaign leads...',
                              prefixIcon: Icon(Icons.filter_list_rounded,
                                  size: 18),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Bulk Export:',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        for (final fmt in const [
                          ('csv', 'CSV', Icons.table_rows_outlined),
                          ('xlsx', 'Excel (.xlsx)', Icons.grid_on_rounded),
                          ('json', 'JSON', Icons.data_object_rounded),
                          ('vcf', 'vCard (.vcf)', Icons.contact_page_outlined),
                        ])
                          OutlinedButton.icon(
                            onPressed: activeList.leads.isEmpty
                                ? null
                                : () => _export(activeList, fmt.$1),
                            icon: Icon(fmt.$3, size: 16),
                            label: Text(fmt.$2),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Saved Leads List
            if (filteredLeads.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'No leads in this folder yet. Open any Lead Dossier and tap "Save to List".',
                  ),
                ),
              )
            else
              ...filteredLeads.map(
                (lead) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: colors.accent.withValues(alpha: 0.2),
                        child: Text(
                          lead.initials,
                          style: TextStyle(
                            color: colors.highlight,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      title: Text(
                        lead.fullName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${lead.jobTitle} • ${lead.company} • ${lead.location.shortLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        tooltip: 'Remove from list',
                        onPressed: () => ref
                            .read(savedListsProvider.notifier)
                            .removeLeadFromList(activeList.id, lead.id),
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                      onTap: () {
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
                      },
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
