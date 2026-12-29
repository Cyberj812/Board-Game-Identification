/// Query and title normalization used by search ranking and OCR matching.
class TextNormalize {
  static const _articles = {'the', 'a', 'an'};

  static const _diacritics = {
    'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'ā': 'a',
    'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ē': 'e',
    'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', 'ī': 'i',
    'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ø': 'o', 'ō': 'o',
    'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ū': 'u',
    'ý': 'y', 'ÿ': 'y',
    'ñ': 'n', 'ç': 'c', 'ß': 'ss',
    'æ': 'ae', 'œ': 'oe',
  };

  static String decodeHtmlEntities(String input) {
    var s = input;
    const named = {
      '&amp;': '&',
      '&quot;': '"',
      '&apos;': "'",
      '&#39;': "'",
      '&lt;': '<',
      '&gt;': '>',
      '&nbsp;': ' ',
      '&ndash;': '-',
      '&mdash;': '-',
      '&rsquo;': "'",
      '&lsquo;': "'",
      '&rdquo;': '"',
      '&ldquo;': '"',
    };
    named.forEach((k, v) => s = s.replaceAll(k, v));
    s = s.replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'), (m) {
      final code = int.tryParse(m.group(1)!, radix: 16);
      return code == null ? m.group(0)! : String.fromCharCode(code);
    });
    s = s.replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
      final code = int.tryParse(m.group(1)!);
      return code == null ? m.group(0)! : String.fromCharCode(code);
    });
    return s;
  }

  static String stripDiacritics(String input) {
    final buf = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      buf.write(_diacritics[ch] ?? _diacritics[ch.toLowerCase()] ?? ch);
    }
    return buf.toString();
  }

  /// Lowercase, decode entities, strip diacritics/punctuation, collapse space.
  static String normalize(String input, {bool stripArticles = true}) {
    var s = decodeHtmlEntities(input).toLowerCase().trim();
    s = stripDiacritics(s);
    s = s.replaceAll(RegExp(r"[''`´’]"), '');
    s = s.replaceAll('&', ' and ');
    s = s.replaceAll(RegExp(r'[:/\\|]+'), ' ');
    s = s.replaceAll(RegExp(r'[-–—_]+'), ' ');
    s = s.replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (stripArticles && s.isNotEmpty) {
      final parts = s.split(' ');
      if (parts.length > 1 && _articles.contains(parts.first)) {
        s = parts.sublist(1).join(' ');
      }
    }
    return s;
  }

  static List<String> tokens(String input) {
    final n = normalize(input);
    if (n.isEmpty) return const [];
    return n.split(' ').where((t) => t.isNotEmpty).toList();
  }

  static int levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    final prev = List<int>.generate(b.length + 1, (i) => i);
    final curr = List<int>.filled(b.length + 1, 0);
    for (var i = 1; i <= a.length; i++) {
      curr[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        curr[j] = [
          prev[j] + 1,
          curr[j - 1] + 1,
          prev[j - 1] + cost,
        ].reduce((x, y) => x < y ? x : y);
      }
      for (var j = 0; j <= b.length; j++) {
        prev[j] = curr[j];
      }
    }
    return prev[b.length];
  }

  static double similarity(String a, String b) {
    final na = normalize(a);
    final nb = normalize(b);
    if (na.isEmpty && nb.isEmpty) return 1;
    if (na.isEmpty || nb.isEmpty) return 0;
    if (na == nb) return 1;
    final dist = levenshtein(na, nb);
    final maxLen = na.length > nb.length ? na.length : nb.length;
    return 1 - (dist / maxLen);
  }
}
