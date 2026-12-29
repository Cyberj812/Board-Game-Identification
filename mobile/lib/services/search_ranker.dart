import '../models/game.dart';
import 'text_normalize.dart';

class RankedGame {
  final Game game;
  final double score;
  final String reason;

  RankedGame({required this.game, required this.score, required this.reason});
}

/// Ranks BGG/local search hits so the intended base game surfaces first.
class SearchRanker {
  static final _promoHints = RegExp(
    r'\b(promo|promotional|fan[- ]?made|fan expansion|pnp|print and play|mini expansion|mini-expansion)\b',
    caseSensitive: false,
  );
  static final _expansionHints = RegExp(
    r'\b(expansion|expansions|scenario|scenarios)\b',
    caseSensitive: false,
  );

  static bool queryWantsExpansion(String query) {
    final q = query.toLowerCase();
    return _expansionHints.hasMatch(q) ||
        q.contains('promo') ||
        q.contains(':') ||
        q.contains(' - ');
  }

  static List<Game> rank(String query, List<Game> games, {int limit = 40}) {
    final ranked = games
        .map((g) => RankedGame(game: g, score: score(query, g), reason: ''))
        .toList()
      ..sort((a, b) {
        final byScore = b.score.compareTo(a.score);
        if (byScore != 0) return byScore;
        final yearA = int.tryParse(a.game.year) ?? 0;
        final yearB = int.tryParse(b.game.year) ?? 0;
        return yearB.compareTo(yearA);
      });

    final seen = <String>{};
    final out = <Game>[];
    for (final item in ranked) {
      if (item.game.id.isEmpty || seen.contains(item.game.id)) continue;
      seen.add(item.game.id);
      out.add(item.game);
      if (out.length >= limit) break;
    }
    return out;
  }

  static double score(String query, Game game) {
    final q = TextNormalize.normalize(query);
    if (q.isEmpty) return 0;

    final names = <String>{
      game.name,
      ...game.alternateNames,
    }.where((n) => n.trim().isNotEmpty).toList();

    var best = 0.0;
    for (final name in names) {
      best = best < _scoreName(q, query, name) ? _scoreName(q, query, name) : best;
    }

    final wantsExpansion = queryWantsExpansion(query);
    final isExpansion = game.itemType == 'boardgameexpansion' ||
        _expansionHints.hasMatch(game.name);
    final isPromo = _promoHints.hasMatch(game.name);

    if (isExpansion) {
      best += wantsExpansion ? 40 : -180;
    } else {
      best += wantsExpansion ? -20 : 55;
    }
    if (isPromo) {
      best += wantsExpansion ? -10 : -120;
    }

    if (game.year.isNotEmpty) best += 4;
    if (game.rank != null && game.rank! > 0 && game.rank! < 500) {
      best += (500 - game.rank!) / 50;
    }
    if (game.displayImage != null) best += 3;

    // Prefer tighter titles when scores are otherwise close.
    final nameLen = TextNormalize.normalize(game.name).length;
    if (nameLen > 0) {
      best += (40 - (nameLen - q.length).abs()).clamp(0, 20) / 10;
    }
    return best;
  }

  static double _scoreName(String normalizedQuery, String rawQuery, String name) {
    final n = TextNormalize.normalize(name);
    if (n.isEmpty) return 0;
    if (n == normalizedQuery) return 1000;
    if (TextNormalize.normalize(name, stripArticles: false) ==
        TextNormalize.normalize(rawQuery, stripArticles: false)) {
      return 980;
    }
    if (n.startsWith(normalizedQuery)) {
      return 820.0 - (n.length - normalizedQuery.length);
    }
    if (normalizedQuery.startsWith(n) && n.length >= 4) return 760;

    final qTokens = TextNormalize.tokens(normalizedQuery);
    final nTokens = TextNormalize.tokens(n);
    if (qTokens.isEmpty || nTokens.isEmpty) return 0;

    final qSet = qTokens.toSet();
    final nSet = nTokens.toSet();
    final overlap = qSet.intersection(nSet).length;
    final union = qSet.union(nSet).length;
    final jaccard = union == 0 ? 0.0 : overlap / union;

    var tokenScore = 0.0;
    if (overlap == qTokens.length) {
      tokenScore = 640 + (jaccard * 80);
    } else if (overlap > 0) {
      tokenScore = 280 + (jaccard * 200);
    }

    if (n.contains(normalizedQuery)) {
      tokenScore = tokenScore < 700 ? 700 : tokenScore;
    }

    final sim = TextNormalize.similarity(normalizedQuery, n);
    var fuzzy = 0.0;
    if (sim >= 0.92) {
      fuzzy = 780;
    } else if (sim >= 0.84) {
      fuzzy = 560;
    } else if (sim >= 0.72) {
      fuzzy = 360;
    } else if (sim >= 0.6) {
      fuzzy = 180;
    }

    // Token-level typo tolerance: "wingzpan" vs "wingspan"
    var typoHits = 0;
    for (final qt in qTokens) {
      for (final nt in nTokens) {
        if (qt == nt) {
          typoHits++;
          break;
        }
        if (qt.length >= 4 &&
            nt.length >= 4 &&
            TextNormalize.levenshtein(qt, nt) <= (qt.length >= 8 ? 2 : 1)) {
          typoHits++;
          break;
        }
      }
    }
    if (typoHits == qTokens.length && qTokens.isNotEmpty) {
      fuzzy = fuzzy < 520 ? 520 : fuzzy;
    }

    return [tokenScore, fuzzy, jaccard * 120].reduce((a, b) => a > b ? a : b);
  }

  static List<Game> localMatches(String query, Iterable<Game> pool, {int limit = 12}) {
    final q = query.trim();
    if (q.length < 2) return const [];
    final hits = pool.where((g) => score(q, g) >= 180).toList();
    return rank(q, hits, limit: limit);
  }
}
