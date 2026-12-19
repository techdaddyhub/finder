import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../../core/motion/finder_motion.dart';
import '../../core/theme/finder_colors.dart';
import '../../core/theme/finder_theme.dart';
import '../../models/lead_dossier.dart';
import '../../providers/finder_providers.dart';
import '../results/lead_dossier_drawer.dart';

/// Interactive World Map View (Global Lead Radar) using flutter_map +
/// flutter_map_marker_cluster with CartoDB Dark Matter / Positron tiles.
class WorldMapScreen extends ConsumerStatefulWidget {
  const WorldMapScreen({super.key});

  @override
  ConsumerState<WorldMapScreen> createState() => _WorldMapScreenState();
}

class _WorldMapScreenState extends ConsumerState<WorldMapScreen> {
  final MapController _mapController = MapController();
  bool _showHeatmap = false;
  String? _activeIndustry;
  LeadDossier? _focusedLead;

  Future<void> _searchVisibleArea() async {
    try {
      final bounds = _mapController.camera.visibleBounds;
      final currentFilters = ref.read(searchFeedProvider).filters;
      await ref.read(searchFeedProvider.notifier).runSearch(
            currentFilters.copyWith(
              bounds: GeoBoundsFilter(
                north: bounds.north,
                south: bounds.south,
                east: bounds.east,
                west: bounds.west,
              ),
            ),
          );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final colors = context.finderColors;
    final feed = ref.watch(searchFeedProvider);
    final reducedMotion = ref.watch(settingsProvider).reducedMotion;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 560;

    final allLeads = feed.leads;
    final leads = _activeIndustry == null
        ? allLeads
        : allLeads.where((l) => l.industryNiche == _activeIndustry).toList();

    final tileUrl = isDark
        ? 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png'
        : 'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png';

    final markers = leads.map((lead) {
      final isNewest = feed.newestLeadId == lead.id;
      final isFocused = _focusedLead?.id == lead.id;

      return Marker(
        point: LatLng(lead.location.lat, lead.location.lng),
        width: 56,
        height: 56,
        child: GestureDetector(
          onTap: () {
            setState(() => _focusedLead = lead);
            ref.read(searchFeedProvider.notifier).selectLead(lead.id);
          },
          child: RadarPulseRing(
            size: 54,
            animate: !reducedMotion && (isNewest || isFocused),
            child: Container(
              width: isFocused ? 36 : 30,
              height: isFocused ? 36 : 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isFocused
                    ? FinderColors.darkHighlight
                    : FinderColors.darkAccent,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: FinderColors.darkHighlight.withValues(alpha: 0.45),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  lead.initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }).toList();

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: const MapOptions(
              initialCenter: LatLng(24.0, 12.0),
              initialZoom: 2.3,
              minZoom: 1.5,
              maxZoom: 16.0,
            ),
            children: [
              TileLayer(
                urlTemplate: tileUrl,
                subdomains: const ['a', 'b', 'c', 'd'],
                userAgentPackageName: 'com.finder.b2b',
              ),
              if (_showHeatmap)
                CircleLayer(
                  circles: leads
                      .map(
                        (l) => CircleMarker(
                          point: LatLng(l.location.lat, l.location.lng),
                          radius: 34,
                          color:
                              FinderColors.darkHighlight.withValues(alpha: 0.22),
                          borderStrokeWidth: 1.5,
                          borderColor:
                              FinderColors.darkAccent.withValues(alpha: 0.55),
                        ),
                      )
                      .toList(),
                ),
              MarkerClusterLayerWidget(
                options: MarkerClusterLayerOptions(
                  maxClusterRadius: 52,
                  size: const Size(44, 44),
                  markers: markers,
                  builder: (context, clusterMarkers) {
                    return Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [
                            FinderColors.darkAccent,
                            FinderColors.darkHighlight,
                          ],
                        ),
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: FinderColors.darkHighlight
                                .withValues(alpha: 0.4),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          '${clusterMarkers.length}',
                          style: FinderTheme.dataStyle(
                            context,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),

          // Top Floating Glassmorphic Filter Bar (mobile-safe, zero overflow)
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isCompact ? 10 : 12,
                      vertical: isCompact ? 8 : 10,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.radar_rounded,
                              color: colors.highlight,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                isCompact
                                    ? 'Radar • ${leads.length} leads'
                                    : 'Global Lead Radar • ${leads.length} pinned',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: FinderTheme.dataStyle(
                                  context,
                                  fontSize: isCompact ? 12.5 : 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (isCompact) ...[
                              IconButton.filledTonal(
                                tooltip: 'Toggle Heatmap',
                                visualDensity: VisualDensity.compact,
                                isSelected: _showHeatmap,
                                onPressed: () =>
                                    setState(() => _showHeatmap = !_showHeatmap),
                                icon: Icon(
                                  Icons.blur_on_rounded,
                                  size: 18,
                                  color: _showHeatmap
                                      ? colors.highlight
                                      : colors.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 4),
                              IconButton.outlined(
                                tooltip: 'Open List View',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => context.go('/feed'),
                                icon: const Icon(
                                  Icons.view_list_rounded,
                                  size: 18,
                                ),
                              ),
                            ] else ...[
                              FilterChip(
                                avatar:
                                    const Icon(Icons.blur_on_rounded, size: 15),
                                label: const Text('Heatmap'),
                                selected: _showHeatmap,
                                onSelected: (v) =>
                                    setState(() => _showHeatmap = v),
                              ),
                              const SizedBox(width: 6),
                              OutlinedButton.icon(
                                onPressed: () => context.go('/feed'),
                                icon: const Icon(
                                  Icons.view_list_rounded,
                                  size: 16,
                                ),
                                label: const Text('List'),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  label: const Text('All'),
                                  selected: _activeIndustry == null,
                                  onSelected: (_) =>
                                      setState(() => _activeIndustry = null),
                                ),
                              ),
                              for (final preset in kDefaultIndustryPresets)
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ChoiceChip(
                                    visualDensity: VisualDensity.compact,
                                    label: Text(preset.name),
                                    selected: _activeIndustry == preset.niche,
                                    onSelected: (_) => setState(
                                      () => _activeIndustry = preset.niche,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Bottom Stacked Controls: "Search this area" cleanly above focused card (zero overlap!)
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TactilePress(
                      reducedMotion: reducedMotion,
                      borderRadius: 24,
                      onTap: _searchVisibleArea,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              FinderColors.darkAccent,
                              FinderColors.darkHighlight,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.35),
                              blurRadius: 14,
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.my_location_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                            SizedBox(width: 7),
                            Text(
                              'Search this area',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_focusedLead != null) ...[
                      const SizedBox(height: 10),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Card(
                          elevation: 6,
                          margin: EdgeInsets.zero,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 21,
                                      backgroundColor:
                                          colors.accent.withValues(alpha: 0.2),
                                      child: Text(
                                        _focusedLead!.initials,
                                        style: FinderTheme.metricStyle(
                                          context,
                                          fontSize: 14,
                                          color: colors.highlight,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            _focusedLead!.fullName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium
                                                ?.copyWith(fontSize: 15),
                                          ),
                                          Text(
                                            '${_focusedLead!.jobTitle} • ${_focusedLead!.company}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${_focusedLead!.location.shortLabel} • ${_focusedLead!.primaryEmail?.address ?? ''}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: FinderTheme.dataStyle(
                                              context,
                                              fontSize: 11.5,
                                              color: colors.highlight,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    TextButton(
                                      onPressed: () =>
                                          setState(() => _focusedLead = null),
                                      child: const Text('Dismiss'),
                                    ),
                                    const SizedBox(width: 8),
                                    FilledButton.icon(
                                      onPressed: () {
                                        final lead = _focusedLead!;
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
                                      icon: const Icon(
                                        Icons.badge_outlined,
                                        size: 16,
                                      ),
                                      label: const Text('Open Dossier'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
