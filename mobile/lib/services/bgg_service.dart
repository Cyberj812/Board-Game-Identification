import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/game.dart';
import 'bgg_xml.dart';
import 'search_ranker.dart';
import 'text_normalize.dart';

enum BggFailureKind { none, offline, timeout, rateLimited, queued, unauthorized, parse, http }

class BggSearchResult {
  final List<Game> games;
  final BggFailureKind failure;
  final String? message;
  final bool usedToken;

  const BggSearchResult({
    required this.games,
    this.failure = BggFailureKind.none,
    this.message,
    this.usedToken = false,
  });

  bool get ok => failure == BggFailureKind.none;
}

class BggService {
  static const String _base = 'https://boardgamegeek.com/xmlapi2';
  final String? token;
  final http.Client _client;
  final Duration timeout;
  final bool closeClient;

  BggService({
    this.token,
    http.Client? client,
    this.timeout = const Duration(seconds: 12),
    this.closeClient = false,
  }) : _client = client ?? http.Client();

  bool get hasToken => token != null && token!.trim().isNotEmpty;

  Map<String, String> get _headers {
    final h = {
      'User-Agent': 'BoardGameSnap/1.1 (Flutter App)',
      'Accept': 'application/xml,text/xml;q=0.9,*/*;q=0.8',
    };
    if (hasToken) {
      h['Authorization'] = 'Bearer ${token!.trim()}';
    }
    return h;
  }

  void dispose() {
    if (closeClient) _client.close();
  }

  Future<BggSearchResult> searchGames(
    String query, {
    int limit = 30,
    bool includeExpansions = true,
  }) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      return const BggSearchResult(games: []);
    }

    final types = includeExpansions
        ? 'boardgame,boardgameexpansion'
        : 'boardgame';
    final encoded = Uri.encodeQueryComponent(trimmed);
    final url = '$_base/search?query=$encoded&type=$types';

    final fetched = await _getXml(url);
    if (!fetched.ok) {
      return BggSearchResult(
        games: const [],
        failure: fetched.failure,
        message: fetched.message,
        usedToken: hasToken,
      );
    }

    try {
      final parsed = BggXml.parseSearch(fetched.body!, limit: 80);
      final ranked = SearchRanker.rank(trimmed, parsed, limit: limit);
      return BggSearchResult(games: ranked, usedToken: hasToken);
    } catch (_) {
      return BggSearchResult(
        games: const [],
        failure: BggFailureKind.parse,
        message: 'Could not read BGG search results.',
        usedToken: hasToken,
      );
    }
  }

  Future<Game?> getGameDetails(String id) async {
    if (id.trim().isEmpty || id.startsWith('manual_')) return null;
    final fetched = await _getXml('$_base/thing?id=${Uri.encodeQueryComponent(id)}&stats=1');
    if (!fetched.ok || fetched.body == null) return null;
    try {
      return BggXml.parseThingDocument(fetched.body!, fallbackId: id);
    } catch (_) {
      return null;
    }
  }

  /// Batch hydrate search hits so results can show year, type, and thumbnails.
  Future<List<Game>> getGameDetailsBatch(List<String> ids) async {
    final clean = ids.where((id) => id.isNotEmpty && !id.startsWith('manual_')).toSet().toList();
    if (clean.isEmpty) return [];
    final out = <Game>[];
    for (var i = 0; i < clean.length; i += 20) {
      final chunk = clean.sublist(i, i + 20 > clean.length ? clean.length : i + 20);
      final fetched = await _getXml(
        '$_base/thing?id=${chunk.join(',')}&stats=1',
      );
      if (!fetched.ok || fetched.body == null) continue;
      try {
        out.addAll(BggXml.parseThingList(fetched.body!));
      } catch (_) {}
    }
    return out;
  }

  Future<List<Game>> fetchHotness() async {
    final fetched = await _getXml('$_base/hot?type=boardgame');
    if (!fetched.ok || fetched.body == null) return [];
    try {
      return BggXml.parseHotness(fetched.body!);
    } catch (_) {
      return [];
    }
  }

  Future<List<Game>> fetchUserCollection(String username) async {
    if (!hasToken) return [];
    final user = username.trim();
    if (user.isEmpty) return [];
    final url =
        '$_base/collection?username=${Uri.encodeQueryComponent(user)}&own=1&subtype=boardgame&excludesubtype=boardgameexpansion';
    final fetched = await _getXml(url, queuedRetries: 6);
    if (!fetched.ok || fetched.body == null) return [];
    try {
      return BggXml.parseCollection(fetched.body!);
    } catch (_) {
      return [];
    }
  }

  Future<_FetchResult> _getXml(String url, {int queuedRetries = 4}) async {
    var attempt = 0;
    const maxAttempts = 4;
    BggFailureKind lastFailure = BggFailureKind.http;
    String? lastMessage;

    while (attempt < maxAttempts) {
      attempt++;
      http.Response resp;
      try {
        resp = await _client.get(Uri.parse(url), headers: _headers).timeout(timeout);
      } on TimeoutException {
        lastFailure = BggFailureKind.timeout;
        lastMessage = 'BoardGameGeek timed out. Try again in a moment.';
        await Future.delayed(Duration(milliseconds: 400 * attempt));
        continue;
      } catch (_) {
        lastFailure = BggFailureKind.offline;
        lastMessage = 'You appear to be offline. Showing saved games when available.';
        await Future.delayed(Duration(milliseconds: 300 * attempt));
        continue;
      }

      if (resp.statusCode == 202) {
        lastFailure = BggFailureKind.queued;
        lastMessage = 'BoardGameGeek is preparing this data…';
        if (attempt <= queuedRetries) {
          await Future.delayed(Duration(milliseconds: 900 * attempt));
          continue;
        }
        break;
      }

      if (resp.statusCode == 429) {
        lastFailure = BggFailureKind.rateLimited;
        lastMessage = 'BoardGameGeek rate-limited this request. Waiting briefly…';
        await Future.delayed(Duration(milliseconds: 1200 * attempt));
        continue;
      }

      if (resp.statusCode == 401 || resp.statusCode == 403) {
        return _FetchResult(
          failure: BggFailureKind.unauthorized,
          message: hasToken
              ? 'BGG rejected the API token. Search still works without a token, but collection import needs a valid one.'
              : 'BGG requires an API token for this request.',
        );
      }

      if (resp.statusCode >= 500) {
        lastFailure = BggFailureKind.http;
        lastMessage = 'BoardGameGeek is temporarily unavailable.';
        await Future.delayed(Duration(milliseconds: 700 * attempt));
        continue;
      }

      final body = _decodeBody(resp);
      if (resp.statusCode == 200 && body.isNotEmpty) {
        if (BggXml.looksLikeHtml(body)) {
          lastFailure = BggFailureKind.parse;
          lastMessage = 'BGG returned a web page instead of game data.';
          continue;
        }
        return _FetchResult(body: body);
      }

      lastFailure = BggFailureKind.http;
      lastMessage = 'BGG returned HTTP ${resp.statusCode}.';
    }

    return _FetchResult(failure: lastFailure, message: lastMessage);
  }

  String _decodeBody(http.Response resp) {
    try {
      return utf8.decode(resp.bodyBytes, allowMalformed: true);
    } catch (_) {
      return resp.body;
    }
  }
}

class _FetchResult {
  final String? body;
  final BggFailureKind failure;
  final String? message;

  _FetchResult({
    this.body,
    this.failure = BggFailureKind.none,
    this.message,
  });

  bool get ok => failure == BggFailureKind.none && body != null;
}

/// Builds BGG search query variants so punctuation-heavy titles still hit.
List<String> bggQueryVariants(String raw) {
  final trimmed = raw.trim();
  if (trimmed.length < 2) return const [];
  final variants = <String>{trimmed};
  final normalized = TextNormalize.normalize(trimmed, stripArticles: false);
  if (normalized.length >= 2) variants.add(normalized);
  final noArticle = TextNormalize.normalize(trimmed);
  if (noArticle.length >= 2) variants.add(noArticle);
  return variants.toList();
}
