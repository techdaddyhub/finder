import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/lead_dossier.dart';
import '../services/finder_api_service.dart';
import '../services/local_cache_service.dart';

final apiServiceProvider = Provider<FinderApiService>((ref) {
  return FinderApiService();
});

final localCacheProvider = Provider<LocalCacheService>((ref) {
  return LocalCacheService();
});

class SettingsNotifier extends StateNotifier<FinderAppSettings> {
  SettingsNotifier(this._cache) : super(const FinderAppSettings()) {
    _hydrate();
  }

  final LocalCacheService _cache;

  Future<void> _hydrate() async {
    final prefs = await _cache.loadUiPrefs();
    state = state.copyWith(
      isDarkMode: prefs.isDark,
      reducedMotion: prefs.reducedMotion,
    );
  }

  Future<void> update(FinderAppSettings next) async {
    state = next;
    await _cache.saveUiPrefs(
      isDark: next.isDarkMode,
      reducedMotion: next.reducedMotion,
    );
  }

  Future<void> toggleDarkMode() async {
    await update(state.copyWith(isDarkMode: !state.isDarkMode));
  }

  Future<void> toggleReducedMotion() async {
    await update(state.copyWith(reducedMotion: !state.reducedMotion));
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, FinderAppSettings>((ref) {
  return SettingsNotifier(
    ref.read(localCacheProvider),
  );
});

class SearchFeedState {
  const SearchFeedState({
    this.filters = const SearchFilters(),
    this.leads = const [],
    this.isStreaming = false,
    this.selectedLeadId,
    this.queriesExecuted = 1,
    this.recentHistory = const [],
    this.newestLeadId,
  });

  final SearchFilters filters;
  final List<LeadDossier> leads;
  final bool isStreaming;
  final String? selectedLeadId;
  final int queriesExecuted;
  final List<String> recentHistory;
  final String? newestLeadId;

  LeadDossier? get selectedLead {
    if (leads.isEmpty) return null;
    if (selectedLeadId == null) return leads.first;
    return leads.where((l) => l.id == selectedLeadId).firstOrNull ?? leads.first;
  }

  SearchFeedState copyWith({
    SearchFilters? filters,
    List<LeadDossier>? leads,
    bool? isStreaming,
    String? selectedLeadId,
    int? queriesExecuted,
    List<String>? recentHistory,
    String? newestLeadId,
  }) {
    return SearchFeedState(
      filters: filters ?? this.filters,
      leads: leads ?? this.leads,
      isStreaming: isStreaming ?? this.isStreaming,
      selectedLeadId: selectedLeadId ?? this.selectedLeadId,
      queriesExecuted: queriesExecuted ?? this.queriesExecuted,
      recentHistory: recentHistory ?? this.recentHistory,
      newestLeadId: newestLeadId ?? this.newestLeadId,
    );
  }
}

class SearchFeedNotifier extends StateNotifier<SearchFeedState> {
  SearchFeedNotifier(this._api, this._cache)
      : super(
          _initialFeedState(),
        ) {
    _loadHistory();
  }

  static SearchFeedState _initialFeedState() {
    final leads = FinderApiService.initialVerifiedLeads();
    return SearchFeedState(
      leads: leads,
      selectedLeadId: leads.isNotEmpty ? leads.first.id : null,
    );
  }

  final FinderApiService _api;
  final LocalCacheService _cache;
  StreamSubscription<List<LeadDossier>>? _streamSub;

  Future<void> _loadHistory() async {
    final hist = await _cache.loadSearchHistory();
    if (hist.isNotEmpty) {
      state = state.copyWith(recentHistory: hist);
    }
  }

  void updateFilters(SearchFilters filters) {
    state = state.copyWith(filters: filters);
  }

  void selectLead(String leadId) {
    state = state.copyWith(selectedLeadId: leadId);
  }

  Future<void> runSearch([SearchFilters? overrideFilters]) async {
    await _streamSub?.cancel();
    final activeFilters = overrideFilters ?? state.filters;

    final label = activeFilters.query.isNotEmpty
        ? activeFilters.query
        : (activeFilters.presetId != null
            ? kDefaultIndustryPresets
                .firstWhere(
                  (p) => p.id == activeFilters.presetId,
                  orElse: () => kDefaultIndustryPresets.first,
                )
                .name
            : (activeFilters.location.isNotEmpty
                ? 'Location: ${activeFilters.location}'
                : 'Global B2B Discovery'));

    final updatedHistory = [
      label,
      ...state.recentHistory.where((h) => h != label),
    ].take(12).toList();
    unawaited(_cache.saveSearchHistory(updatedHistory));

    state = state.copyWith(
      filters: activeFilters,
      leads: const [],
      isStreaming: true,
      queriesExecuted: state.queriesExecuted + 1,
      recentHistory: updatedHistory,
    );

    final collected = <LeadDossier>[];
    _streamSub = _api.streamSearchBatched(activeFilters).listen(
      (batch) {
        if (batch.isEmpty) return;
        collected.addAll(batch);
        state = state.copyWith(
          leads: List<LeadDossier>.unmodifiable(collected),
          selectedLeadId:
              state.selectedLeadId ?? collected.first.id,
          newestLeadId: batch.last.id,
        );
      },
      onDone: () {
        state = state.copyWith(
          isStreaming: false,
          selectedLeadId:
              collected.isNotEmpty ? collected.first.id : state.selectedLeadId,
        );
      },
      onError: (_) {
        state = state.copyWith(isStreaming: false);
      },
    );
  }

  @override
  void dispose() {
    _streamSub?.cancel();
    super.dispose();
  }
}

final searchFeedProvider =
    StateNotifierProvider<SearchFeedNotifier, SearchFeedState>((ref) {
  return SearchFeedNotifier(
    ref.read(apiServiceProvider),
    ref.read(localCacheProvider),
  );
});

class SavedListsNotifier extends StateNotifier<List<SavedCampaignList>> {
  SavedListsNotifier(this._cache) : super(_initialLists()) {
    _hydrate();
  }

  final LocalCacheService _cache;

  static List<SavedCampaignList> _initialLists() {
    final demo = FinderApiService.builtInDemoLeads();
    return [
      SavedCampaignList(
        id: 'list-eu-maritime',
        name: 'Europe Maritime & Wine Q4',
        tags: const ['Europe', 'Tier-1', 'Outbound'],
        leads: demo.take(3).toList(),
        createdAt: DateTime.now().toUtc(),
      ),
      SavedCampaignList(
        id: 'list-global-vc-web3',
        name: 'Global VC & Web3 Decision-Makers',
        tags: const ['VC', 'Web3', 'Priority'],
        leads: demo.skip(4).take(3).toList(),
        createdAt: DateTime.now().toUtc(),
      ),
    ];
  }

  Future<void> _hydrate() async {
    final cached = await _cache.loadSavedLists();
    if (cached.isNotEmpty) {
      state = cached;
    }
  }

  Future<void> createList(String name, List<String> tags) async {
    final next = SavedCampaignList(
      id: 'list-${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      tags: tags,
      leads: const [],
      createdAt: DateTime.now().toUtc(),
    );
    state = [next, ...state];
    await _cache.saveLists(state);
  }

  Future<void> saveLeadToList(String listId, LeadDossier lead) async {
    state = [
      for (final list in state)
        if (list.id == listId)
          list.copyWith(
            leads: list.leads.any((e) => e.id == lead.id)
                ? list.leads
                : [lead, ...list.leads],
          )
        else
          list,
    ];
    await _cache.saveLists(state);
  }

  Future<void> removeLeadFromList(String listId, String leadId) async {
    state = [
      for (final list in state)
        if (list.id == listId)
          list.copyWith(
            leads: list.leads.where((e) => e.id != leadId).toList(),
          )
        else
          list,
    ];
    await _cache.saveLists(state);
  }
}

final savedListsProvider =
    StateNotifierProvider<SavedListsNotifier, List<SavedCampaignList>>((ref) {
  return SavedListsNotifier(ref.read(localCacheProvider));
});

/// Real-time computed analytics derived live from indexed leads & search state.
final analyticsProvider = Provider<AnalyticsData>((ref) {
  final feed = ref.watch(searchFeedProvider);
  final leads = feed.leads.isNotEmpty
      ? feed.leads
      : FinderApiService.initialVerifiedLeads();

  final verified =
      leads.where((l) => l.emails.any((e) => e.mxVerified)).length;
  final rate = leads.isEmpty ? 0.0 : (verified / leads.length) * 100.0;

  final countries = <String, int>{};
  final industries = <String, int>{};
  final socials = <String, int>{
    'LinkedIn': 0,
    'X': 0,
    'Instagram': 0,
    'Facebook': 0,
    'WeChat': 0,
    'TikTok': 0,
    'Discord': 0,
    'GitHub': 0,
    'YouTube': 0,
  };

  for (final lead in leads) {
    countries[lead.location.country] =
        (countries[lead.location.country] ?? 0) + 1;
    industries[lead.industryNiche] = (industries[lead.industryNiche] ?? 0) + 1;
    if (lead.socials.linkedin != null) socials['LinkedIn'] = socials['LinkedIn']! + 1;
    if (lead.socials.xTwitter != null) socials['X'] = socials['X']! + 1;
    if (lead.socials.instagram != null) socials['Instagram'] = socials['Instagram']! + 1;
    if (lead.socials.facebook != null) socials['Facebook'] = socials['Facebook']! + 1;
    if (lead.socials.wechat != null) socials['WeChat'] = socials['WeChat']! + 1;
    if (lead.socials.tiktok != null) socials['TikTok'] = socials['TikTok']! + 1;
    if (lead.socials.discord != null) socials['Discord'] = socials['Discord']! + 1;
    if (lead.socials.github != null) socials['GitHub'] = socials['GitHub']! + 1;
    if (lead.socials.youtube != null) socials['YouTube'] = socials['YouTube']! + 1;
  }

  return AnalyticsData(
    queriesExecuted: feed.queriesExecuted,
    totalLeadsIndexed: leads.length,
    verifiedEmailRate: double.parse(rate.toStringAsFixed(1)),
    countryBreakdown: countries,
    socialCoverage: socials,
    industryBreakdown: industries,
  );
});
