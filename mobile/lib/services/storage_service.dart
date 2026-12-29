import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/game.dart';
import '../models/game_list.dart';
import '../models/scan_record.dart';

class StorageService {
  static const _listsKey = 'game_lists_v2';
  static const _legacyCollection = 'myCollection';
  static const _legacyWishlist = 'wishlist';
  static const _rulebooksKey = 'rulebooks';
  static const _historyKey = 'scan_history_v1';
  static const _cacheKey = 'game_cache_v1';
  static const _popularKey = 'popular_games_v1';
  static const _houseKey = 'house_rules_v1';
  static const _themeKey = 'theme_mode_v1';
  static const _cacheLimit = 80;
  static const _historyLimit = 60;

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<List<GameList>> loadLists() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_listsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List;
        final lists = decoded
            .whereType<Map>()
            .map((e) => GameList.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        return _ensureBuiltIns(lists);
      } catch (_) {}
    }
    return _migrateLegacy(prefs);
  }

  Future<void> saveLists(List<GameList> lists) async {
    final prefs = await _prefs;
    await prefs.setString(
      _listsKey,
      jsonEncode(lists.map((l) => l.toJson()).toList()),
    );
  }

  Future<List<GameList>> _migrateLegacy(SharedPreferences prefs) async {
    final lists = GameList.defaults();
    List<Game> parseList(String key) {
      final items = prefs.getStringList(key) ?? [];
      final games = <Game>[];
      for (final jsonStr in items) {
        try {
          games.add(Game.fromJson(jsonDecode(jsonStr) as Map<String, dynamic>));
        } catch (_) {}
      }
      return games;
    }

    final owned = parseList(_legacyCollection);
    final wish = parseList(_legacyWishlist);
    final migrated = [
      lists[0].copyWith(games: owned),
      lists[1].copyWith(games: wish),
      lists[2],
    ];
    await saveLists(migrated);
    return migrated;
  }

  List<GameList> _ensureBuiltIns(List<GameList> lists) {
    final byId = {for (final l in lists) l.id: l};
    final out = <GameList>[];
    for (final builtIn in GameList.defaults()) {
      out.add(byId.remove(builtIn.id) ?? builtIn);
    }
    out.addAll(byId.values);
    return out;
  }

  Future<List<Rulebook>> loadRulebooks() async {
    final prefs = await _prefs;
    final items = prefs.getStringList(_rulebooksKey) ?? [];
    final books = <Rulebook>[];
    for (final jsonStr in items) {
      try {
        books.add(Rulebook.fromJson(jsonDecode(jsonStr) as Map<String, dynamic>));
      } catch (_) {}
    }
    return books;
  }

  Future<void> saveRulebooks(List<Rulebook> books) async {
    final prefs = await _prefs;
    await prefs.setStringList(
      _rulebooksKey,
      books.map((r) => jsonEncode(r.toJson())).toList(),
    );
  }

  Future<List<ScanRecord>> loadHistory() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_historyKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .whereType<Map>()
          .map((e) => ScanRecord.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveHistory(List<ScanRecord> records) async {
    final prefs = await _prefs;
    final trimmed = records.take(_historyLimit).toList();
    await prefs.setString(
      _historyKey,
      jsonEncode(trimmed.map((r) => r.toJson()).toList()),
    );
  }

  Future<Map<String, Game>> loadCache() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_cacheKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (k, v) => MapEntry(k, Game.fromJson(Map<String, dynamic>.from(v as Map))),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> saveCache(Map<String, Game> cache) async {
    final prefs = await _prefs;
    final entries = cache.entries.toList();
    if (entries.length > _cacheLimit) {
      entries.removeRange(0, entries.length - _cacheLimit);
    }
    final map = {for (final e in entries) e.key: e.value.toJson()};
    await prefs.setString(_cacheKey, jsonEncode(map));
  }

  Future<List<Game>> loadPopular() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_popularKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .whereType<Map>()
          .map((e) => Game.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> savePopular(List<Game> games) async {
    final prefs = await _prefs;
    await prefs.setString(
      _popularKey,
      jsonEncode(games.map((g) => g.toJson()).toList()),
    );
  }

  Future<Map<String, String>> loadHouseRules() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_houseKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, '$v'));
    } catch (_) {
      return {};
    }
  }

  Future<void> saveHouseRules(Map<String, String> notes) async {
    final prefs = await _prefs;
    await prefs.setString(_houseKey, jsonEncode(notes));
  }

  Future<String> loadThemeMode() async {
    final prefs = await _prefs;
    return prefs.getString(_themeKey) ?? 'system';
  }

  Future<void> saveThemeMode(String mode) async {
    final prefs = await _prefs;
    await prefs.setString(_themeKey, mode);
  }
}
