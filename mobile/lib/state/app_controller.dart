import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_config.dart';
import '../data/popular_games.dart';
import '../models/game.dart';
import '../models/game_list.dart';
import '../models/scan_record.dart';
import '../services/bgg_service.dart';
import '../services/ocr_service.dart';
import '../services/search_ranker.dart';
import '../services/storage_service.dart';

class AppController extends ChangeNotifier {
  AppController({
    StorageService? storage,
    BggService? bgg,
    OcrService? ocr,
  })  : storage = storage ?? StorageService(),
        ocr = ocr ?? OcrService(),
        _bggOverride = bgg;

  final StorageService storage;
  final OcrService ocr;
  final BggService? _bggOverride;
  final _secureStorage = const FlutterSecureStorage();

  late BggService bgg;
  bool ready = false;
  String themeModeName = 'system';
  String bggUsername = '';
  String? bggToken;
  bool get hasToken => bggToken != null && bggToken!.trim().isNotEmpty;

  List<GameList> lists = GameList.defaults();
  List<Rulebook> rulebooks = [];
  List<ScanRecord> history = [];
  Map<String, Game> cache = {};
  List<Game> popular = List<Game>.from(kBundledPopularGames);
  Map<String, String> houseRules = {};
  bool popularFromCache = false;
  bool popularOffline = false;

  GameList get owned => lists.firstWhere((l) => l.id == 'owned', orElse: () => lists.first);
  GameList get wishlist => lists.firstWhere((l) => l.id == 'wishlist', orElse: () => lists.first);

  ThemeMode get themeMode {
    switch (themeModeName) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Iterable<Game> get allKnownGames sync* {
    final seen = <String>{};
    for (final list in lists) {
      for (final g in list.games) {
        if (seen.add(g.id)) yield g;
      }
    }
    for (final g in cache.values) {
      if (seen.add(g.id)) yield g;
    }
    for (final g in popular) {
      if (seen.add(g.id)) yield g;
    }
    for (final record in history) {
      final g = record.game;
      if (g != null && seen.add(g.id)) yield g;
    }
  }

  Future<void> init({bool refreshNetwork = true}) async {
    themeModeName = await storage.loadThemeMode();
    lists = await storage.loadLists();
    rulebooks = await storage.loadRulebooks();
    history = await storage.loadHistory();
    cache = await storage.loadCache();
    houseRules = await storage.loadHouseRules();
    final cachedPopular = await storage.loadPopular();
    if (cachedPopular.isNotEmpty) {
      popular = cachedPopular;
      popularFromCache = true;
    }
    await _loadCredentials();
    ready = true;
    notifyListeners();
    if (refreshNetwork) {
      unawaited(refreshPopular());
    }
  }

  Future<void> _loadCredentials() async {
    String? storedUser;
    String? storedToken;
    try {
      storedUser = await _secureStorage
          .read(key: 'bgg_username')
          .timeout(const Duration(seconds: 2), onTimeout: () => null);
      storedToken = await _secureStorage
          .read(key: 'bgg_token')
          .timeout(const Duration(seconds: 2), onTimeout: () => null);
    } catch (_) {}

    bggUsername = (storedUser != null && storedUser.trim().isNotEmpty)
        ? storedUser.trim()
        : AppConfig.bggUsername.trim();
    final token = (storedToken != null && storedToken.trim().isNotEmpty)
        ? storedToken.trim()
        : AppConfig.bggToken.trim();
    bggToken = token.isEmpty ? null : token;
    bgg = _bggOverride ?? BggService(token: bggToken);
  }

  Future<void> saveCredentials(String username, String token) async {
    bggUsername = username.trim();
    bggToken = token.trim().isEmpty ? null : token.trim();
    try {
      await _secureStorage.write(key: 'bgg_username', value: bggUsername);
      await _secureStorage.write(key: 'bgg_token', value: bggToken ?? '');
    } catch (_) {}
    if (_bggOverride == null) {
      bgg = BggService(token: bggToken);
    }
    notifyListeners();
  }

  Future<void> setThemeMode(String mode) async {
    themeModeName = mode;
    await storage.saveThemeMode(mode);
    notifyListeners();
  }

  Game applyLocalMeta(Game game) {
    final cached = cache[game.id];
    var merged = cached == null ? game : game.mergeDetails(cached);
    final notes = houseRules[game.id];
    if (notes != null && notes.isNotEmpty) {
      merged = merged.copyWith(houseRules: notes);
    }
    for (final list in lists) {
      final match = list.games.where((g) => g.id == game.id);
      if (match.isNotEmpty) {
        merged = merged.mergeDetails(match.first);
        if (match.first.playLogs.isNotEmpty) {
          merged = merged.copyWith(playLogs: match.first.playLogs);
        }
        break;
      }
    }
    return merged;
  }

  Future<void> cacheGame(Game game) async {
    cache[game.id] = game.copyWith(fromCache: true);
    await storage.saveCache(cache);
  }

  Future<Game> loadGame(Game partial) async {
    final local = applyLocalMeta(partial);
    if (partial.isManual) return local;
    try {
      final live = await bgg.getGameDetails(partial.id);
      if (live != null) {
        final merged = local.mergeDetails(live).copyWith(fromCache: false);
        await cacheGame(merged);
        notifyListeners();
        return applyLocalMeta(merged);
      }
    } catch (_) {}
    if (cache.containsKey(partial.id)) {
      return applyLocalMeta(cache[partial.id]!.copyWith(fromCache: true));
    }
    return local.copyWith(fromCache: true);
  }

  Future<void> refreshPopular() async {
    try {
      final hot = await bgg.fetchHotness();
      if (hot.isNotEmpty) {
        popular = hot;
        popularFromCache = false;
        popularOffline = false;
        await storage.savePopular(hot);
        notifyListeners();
        return;
      }
    } catch (_) {}
    popularOffline = true;
    if (popular.isEmpty) {
      popular = List<Game>.from(kBundledPopularGames);
    }
    popularFromCache = true;
    notifyListeners();
  }

  List<Game> instantLocalSearch(String query) {
    return SearchRanker.localMatches(query, allKnownGames, limit: 12);
  }

  Future<void> persistLists() async {
    await storage.saveLists(lists);
    notifyListeners();
  }

  Future<void> addGameToList(String listId, Game game) async {
    final idx = lists.indexWhere((l) => l.id == listId);
    if (idx == -1) return;
    final list = lists[idx];
    if (list.contains(game.id)) return;
    lists[idx] = list.copyWith(games: [...list.games, game]);
    await cacheGame(game);
    await persistLists();
  }

  Future<void> removeGameFromList(String listId, String gameId) async {
    final idx = lists.indexWhere((l) => l.id == listId);
    if (idx == -1) return;
    lists[idx] = lists[idx].copyWith(
      games: lists[idx].games.where((g) => g.id != gameId).toList(),
    );
    await persistLists();
  }

  Future<void> toggleGameInList(String listId, Game game) async {
    final list = lists.firstWhere((l) => l.id == listId);
    if (list.contains(game.id)) {
      await removeGameFromList(listId, game.id);
    } else {
      await addGameToList(listId, game);
    }
  }

  bool isInList(String listId, String gameId) {
    return lists.any((l) => l.id == listId && l.contains(gameId));
  }

  Future<void> createList(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    lists = [
      ...lists,
      GameList(
        id: 'list_${DateTime.now().millisecondsSinceEpoch}',
        name: trimmed,
      ),
    ];
    await persistLists();
  }

  Future<void> renameList(String listId, String name) async {
    final idx = lists.indexWhere((l) => l.id == listId);
    if (idx == -1 || lists[idx].builtIn) return;
    lists[idx] = lists[idx].copyWith(name: name.trim());
    await persistLists();
  }

  Future<void> deleteList(String listId) async {
    lists = lists.where((l) => l.id != listId || l.builtIn).toList();
    await persistLists();
  }

  Future<void> updateGameInLists(Game game) async {
    lists = lists
        .map((list) => list.copyWith(
              games: list.games.map((g) => g.id == game.id ? game : g).toList(),
            ))
        .toList();
    await persistLists();
  }

  Future<void> saveHouseRules(String gameId, String notes) async {
    final trimmed = notes.trim();
    if (trimmed.isEmpty) {
      houseRules.remove(gameId);
    } else {
      houseRules[gameId] = trimmed;
    }
    await storage.saveHouseRules(houseRules);
    for (final list in lists) {
      for (var i = 0; i < list.games.length; i++) {
        if (list.games[i].id == gameId) {
          list.games[i] = list.games[i].copyWith(
            houseRules: trimmed.isEmpty ? null : trimmed,
            clearHouseRules: trimmed.isEmpty,
          );
        }
      }
    }
    await persistLists();
  }

  String? houseRulesFor(String gameId) => houseRules[gameId];

  Future<void> addHistory(ScanRecord record) async {
    history = [record, ...history].take(60).toList();
    await storage.saveHistory(history);
    notifyListeners();
  }

  Future<void> deleteHistory(String id) async {
    history = history.where((h) => h.id != id).toList();
    await storage.saveHistory(history);
    notifyListeners();
  }

  Future<void> clearHistory() async {
    history = [];
    await storage.saveHistory(history);
    notifyListeners();
  }

  Future<void> saveRulebooks() async {
    await storage.saveRulebooks(rulebooks);
    notifyListeners();
  }

  Future<int> importBggCollection() async {
    if (!hasToken || bggUsername.isEmpty) return -1;
    final imported = await bgg.fetchUserCollection(bggUsername);
    var added = 0;
    for (final g in imported) {
      if (!owned.contains(g.id)) {
        await addGameToList('owned', g);
        added++;
      }
    }
    return added;
  }

  Future<int> mergeFriendCollection(String blob) async {
    final data = jsonDecode(blob) as Map<String, dynamic>;
    final gamesJson = (data['games'] as List?) ?? [];
    var added = 0;
    for (final j in gamesJson) {
      final g = Game.fromJson(Map<String, dynamic>.from(j as Map));
      if (g.id.isNotEmpty && !owned.contains(g.id)) {
        await addGameToList('owned', g);
        added++;
      }
    }
    return added;
  }

  @override
  void dispose() {
    ocr.dispose();
    super.dispose();
  }
}
