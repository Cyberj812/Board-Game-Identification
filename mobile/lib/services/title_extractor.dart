import 'text_normalize.dart';

class OcrLine {
  final String text;
  final double area;
  final double relativeTop;
  final double relativeHeight;

  const OcrLine({
    required this.text,
    this.area = 1,
    this.relativeTop = 0.3,
    this.relativeHeight = 0.05,
  });
}

class TitleCandidate {
  final String text;
  final double score;

  const TitleCandidate(this.text, this.score);
}

/// Filters box noise and ranks likely game titles from OCR lines.
class TitleExtractor {
  static final _noise = RegExp(
    r'^(\d+\s*(?:[-–]|to)\s*\d+\s*(players?|joueurs?)?|\d+\s*\+?\s*(players?|joueurs?)|ages?\s*\d+\+?|\d+\s*\+|(\d+\s*[-–]\s*\d+\s*(min|mins|minutes))|(\d+\s*(min|mins|minutes))|play(ing)?\s*time|contents?|warning|choking hazard|made in|©|\(c\)|all rights reserved|a game by|designed by|design(ed)?|art(work)? by|illustrated by|published by|publisher)$',
    caseSensitive: false,
  );

  static final _noiseContains = [
    'players',
    'player',
    'minutes',
    'mins',
    'playing time',
    'ages ',
    'age ',
    'warning',
    'choking',
    'contents',
    'rulebook',
    'instructions',
    'copyright',
    'all rights',
    'designed by',
    'a game by',
    'published by',
    'artwork by',
    'illustrated by',
    'www.',
    'http',
    '.com',
    'barcode',
  ];

  static bool isNoise(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return true;
    if (RegExp(r'^\d{8,}$').hasMatch(text.replaceAll(RegExp(r'\s'), ''))) {
      return true; // barcode-like
    }
    if (RegExp(r'^[\d\s\-]+$').hasMatch(text) && text.replaceAll(' ', '').length >= 6) {
      return true;
    }
    final compact = text.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
    if (_noise.hasMatch(compact)) return true;
    if (RegExp(r'^\d+\s*[-–+]\s*\d+$').hasMatch(compact)) return true;
    if (RegExp(r'^\d+\+$').hasMatch(compact)) return true;
    if (RegExp(r'^\d+\s*(min|mins|minutes)$').hasMatch(compact)) return true;
    if (RegExp(r'^(for\s+)?\d+\s*(?:[-–]|to)\s*\d+\s*players?$').hasMatch(compact)) {
      return true;
    }
    for (final hint in _noiseContains) {
      if (compact.contains(hint) && compact.split(' ').length <= 6) return true;
    }
    // Publisher taglines are often short marketing lines with no unique title words.
    if (compact.length <= 3) return true;
    return false;
  }

  static List<TitleCandidate> extract(List<OcrLine> lines, {int limit = 6}) {
    final scored = <TitleCandidate>[];
    for (final line in lines) {
      final cleaned = line.text.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (isNoise(cleaned)) continue;
      final words = cleaned.split(' ').where((w) => w.isNotEmpty).toList();
      if (words.isEmpty) continue;

      var score = 10.0;
      score += (line.area.clamp(0, 500000) / 8000);
      score += line.relativeHeight * 80;
      if (line.relativeTop <= 0.55) score += 18;
      if (line.relativeTop <= 0.35) score += 10;
      if (words.isNotEmpty && words.length <= 5) score += 12;
      if (words.length > 7) score -= 10;
      if (cleaned == cleaned.toUpperCase() && cleaned.length >= 4) score += 8;
      if (RegExp(r'[A-Za-z]').hasMatch(cleaned)) score += 6;
      if (cleaned.length >= 4 && cleaned.length <= 32) score += 6;

      scored.add(TitleCandidate(cleaned, score));
    }

    scored.sort((a, b) => b.score.compareTo(a.score));

    // Also consider joining the top two prominent lines ("Brass" + "Birmingham").
    if (scored.length >= 2) {
      final joined = '${scored[0].text} ${scored[1].text}'.trim();
      if (!isNoise(joined) && joined.split(' ').length <= 6) {
        scored.insert(0, TitleCandidate(joined, scored[0].score + 4));
      }
    }

    final seen = <String>{};
    final out = <TitleCandidate>[];
    for (final c in scored) {
      final key = TextNormalize.normalize(c.text);
      if (key.isEmpty || seen.contains(key)) continue;
      seen.add(key);
      out.add(c);
      if (out.length >= limit) break;
    }
    return out;
  }

  static String bestQuery(List<OcrLine> lines) {
    final candidates = extract(lines);
    if (candidates.isEmpty) {
      return lines.map((l) => l.text).join(' ').trim();
    }
    return candidates.first.text;
  }
}
