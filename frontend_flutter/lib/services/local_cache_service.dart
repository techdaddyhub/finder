import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/lead_dossier.dart';

class LocalCacheService {
  static const _listsKey = 'finder_saved_lists_v1';
  static const _historyKey = 'finder_search_history_v1';
  static const _themeKey = 'finder_dark_mode_v1';
  static const _motionKey = 'finder_reduced_motion_v1';

  Future<List<SavedCampaignList>> loadSavedLists() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_listsKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(SavedCampaignList.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveLists(List<SavedCampaignList> lists) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _listsKey,
        jsonEncode(lists.map((l) => l.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<List<String>> loadSearchHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(_historyKey) ?? [];
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSearchHistory(List<String> history) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_historyKey, history.take(15).toList());
    } catch (_) {}
  }

  Future<({bool isDark, bool reducedMotion})> loadUiPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (
        isDark: prefs.getBool(_themeKey) ?? true,
        reducedMotion: prefs.getBool(_motionKey) ?? false,
      );
    } catch (_) {
      return (isDark: true, reducedMotion: false);
    }
  }

  Future<void> saveUiPrefs({
    required bool isDark,
    required bool reducedMotion,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_themeKey, isDark);
      await prefs.setBool(_motionKey, reducedMotion);
    } catch (_) {}
  }
}
