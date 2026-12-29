import 'package:xml/xml.dart';

import '../models/game.dart';
import 'text_normalize.dart';

class BggXml {
  static bool looksLikeXml(String body) {
    final trimmed = body.trimLeft();
    return trimmed.startsWith('<?xml') ||
        trimmed.startsWith('<items') ||
        trimmed.startsWith('<item');
  }

  static bool looksLikeHtml(String body) {
    final trimmed = body.trimLeft().toLowerCase();
    return trimmed.startsWith('<!doctype html') || trimmed.startsWith('<html');
  }

  static List<Game> parseSearch(String body, {int limit = 50}) {
    if (body.trim().isEmpty || looksLikeHtml(body)) return [];
    final document = XmlDocument.parse(body);
    final items = document.findAllElements('item');
    final results = <Game>[];
    for (final item in items) {
      if (results.length >= limit) break;
      final id = item.getAttribute('id') ?? '';
      if (id.isEmpty) continue;
      final type = item.getAttribute('type') ?? 'boardgame';

      final nameEls = item.findElements('name').toList();
      String name = 'Unknown';
      final alts = <String>[];
      if (nameEls.isNotEmpty) {
        final primary = nameEls.firstWhere(
          (e) => e.getAttribute('type') == 'primary',
          orElse: () => nameEls.first,
        );
        name = TextNormalize.decodeHtmlEntities(
          primary.getAttribute('value') ?? 'Unknown',
        );
        for (final el in nameEls) {
          final value = TextNormalize.decodeHtmlEntities(
            el.getAttribute('value') ?? '',
          );
          if (value.isNotEmpty && value != name) alts.add(value);
        }
      }

      final yearEl = item.findElements('yearpublished').firstOrNull;
      final year = yearEl?.getAttribute('value') ?? yearEl?.innerText ?? '';

      results.add(Game(
        id: id,
        name: name,
        year: year,
        itemType: type,
        alternateNames: alts,
      ));
    }
    return results;
  }

  static List<Game> parseHotness(String body) {
    if (body.trim().isEmpty || looksLikeHtml(body)) return [];
    final document = XmlDocument.parse(body);
    final items = document.findAllElements('item');
    final results = <Game>[];
    for (final item in items) {
      final id = item.getAttribute('id') ?? '';
      if (id.isEmpty) continue;
      final nameEl = item.findElements('name').firstOrNull;
      final name = TextNormalize.decodeHtmlEntities(
        nameEl?.getAttribute('value') ?? nameEl?.innerText ?? 'Unknown',
      );
      final yearEl = item.findElements('yearpublished').firstOrNull;
      final year = yearEl?.getAttribute('value') ?? '';
      final thumb = item.findElements('thumbnail').firstOrNull?.getAttribute('value') ??
          item.findElements('thumbnail').firstOrNull?.innerText;
      results.add(Game(
        id: id,
        name: name,
        year: year,
        thumbnailUrl: thumb,
        imageUrl: thumb,
        itemType: 'boardgame',
      ));
    }
    return results;
  }

  static Game? parseThingDocument(String body, {String? fallbackId}) {
    if (body.trim().isEmpty || looksLikeHtml(body)) return null;
    final doc = XmlDocument.parse(body);
    final item = doc.findAllElements('item').firstOrNull;
    if (item == null) return null;
    final id = item.getAttribute('id') ?? fallbackId ?? '';
    if (id.isEmpty) return null;
    return parseThing(item, id);
  }

  static List<Game> parseThingList(String body) {
    if (body.trim().isEmpty || looksLikeHtml(body)) return [];
    final doc = XmlDocument.parse(body);
    final results = <Game>[];
    for (final item in doc.findAllElements('item')) {
      final id = item.getAttribute('id') ?? '';
      if (id.isEmpty) continue;
      results.add(parseThing(item, id));
    }
    return results;
  }

  static Game parseThing(XmlElement item, String id) {
    String getValue(String tag) =>
        item.findElements(tag).firstOrNull?.getAttribute('value') ?? '';

    final nameEls = item.findElements('name').toList();
    String primaryName = '';
    final alts = <String>[];
    if (nameEls.isNotEmpty) {
      final primary = nameEls.firstWhere(
        (e) => e.getAttribute('type') == 'primary',
        orElse: () => nameEls.first,
      );
      primaryName = TextNormalize.decodeHtmlEntities(
        primary.getAttribute('value') ?? '',
      );
      for (final el in nameEls) {
        final value = TextNormalize.decodeHtmlEntities(
          el.getAttribute('value') ?? '',
        );
        if (value.isNotEmpty && value != primaryName) alts.add(value);
      }
    }
    if (primaryName.isEmpty) primaryName = 'Unknown';

    final stats =
        item.findElements('statistics').firstOrNull?.findElements('ratings').firstOrNull;

    double? weight;
    int? rank;
    double? rating;
    final weightEl = stats?.findElements('averageweight').firstOrNull;
    if (weightEl != null) {
      weight = double.tryParse(weightEl.getAttribute('value') ?? '');
    }

    final avgEl = stats?.findElements('average').firstOrNull;
    if (avgEl != null) rating = double.tryParse(avgEl.getAttribute('value') ?? '');

    final ranks = stats?.findElements('ranks').firstOrNull?.findElements('rank') ?? [];
    for (final r in ranks) {
      if (r.getAttribute('name') == 'boardgame') {
        final v = r.getAttribute('value');
        if (v != null && v != 'Not Ranked') rank = int.tryParse(v);
      }
    }

    final cats = <String>[];
    final mechs = <String>[];
    final exps = <Expansion>[];

    for (final link in item.findElements('link')) {
      final type = link.getAttribute('type');
      final val = TextNormalize.decodeHtmlEntities(link.getAttribute('value') ?? '');
      final inbound = link.getAttribute('inbound') == 'true';

      if (type == 'boardgamecategory') cats.add(val);
      if (type == 'boardgamemechanic') mechs.add(val);
      if (type == 'boardgameexpansion' && inbound) {
        final eid = link.getAttribute('id') ?? '';
        if (eid.isNotEmpty) exps.add(Expansion(id: eid, name: val));
      }
    }

    final bestPlayers = <int>[];
    for (final poll in item.findElements('poll')) {
      if (poll.getAttribute('name') == 'suggested_numplayers') {
        for (final results in poll.findElements('results')) {
          final npStr = results.getAttribute('numplayers') ?? '';
          final np = int.tryParse(npStr.replaceAll('+', ''));
          if (np == null) continue;
          for (final res in results.findElements('result')) {
            if (res.getAttribute('value') == 'Best') {
              final votes = int.tryParse(res.getAttribute('numvotes') ?? '0') ?? 0;
              if (votes >= 3 && !bestPlayers.contains(np)) bestPlayers.add(np);
            }
          }
        }
      }
    }
    bestPlayers.sort();

    final description = TextNormalize.decodeHtmlEntities(
      item.findElements('description').firstOrNull?.innerText.trim() ?? '',
    );

    return Game(
      id: id,
      name: primaryName,
      year: getValue('yearpublished'),
      minPlayers: int.tryParse(getValue('minplayers')) ?? 0,
      maxPlayers: int.tryParse(getValue('maxplayers')) ?? 0,
      playtime: getValue('playingtime'),
      minAge: getValue('minage'),
      weight: weight,
      rank: rank,
      rating: rating,
      imageUrl: item.findElements('image').firstOrNull?.innerText.trim(),
      thumbnailUrl: item.findElements('thumbnail').firstOrNull?.innerText.trim(),
      description: description.isEmpty ? null : description,
      categories: cats,
      mechanics: mechs,
      expansions: exps,
      bestPlayerCounts: bestPlayers,
      itemType: item.getAttribute('type') ?? 'boardgame',
      alternateNames: alts,
    );
  }

  static List<Game> parseCollection(String body) {
    if (body.trim().isEmpty || looksLikeHtml(body)) return [];
    final document = XmlDocument.parse(body);
    if (document.findAllElements('error').isNotEmpty) return [];
    final items = document.findAllElements('item');
    final results = <Game>[];
    for (final item in items) {
      final id = item.getAttribute('objectid') ?? '';
      if (id.isEmpty) continue;

      final nameEl = item.findElements('name').firstOrNull;
      final name = TextNormalize.decodeHtmlEntities(nameEl?.innerText ?? 'Unknown');
      final yearEl = item.findElements('yearpublished').firstOrNull;
      final year = yearEl?.innerText ?? '';
      final imageUrl = item.findElements('image').firstOrNull?.innerText;
      final thumbnail = item.findElements('thumbnail').firstOrNull?.innerText;

      double? rating;
      final stats = item.findElements('stats').firstOrNull;
      if (stats != null) {
        final ratingEl = stats.findElements('rating').firstOrNull;
        final avgEl = ratingEl?.findElements('average').firstOrNull;
        if (avgEl != null) {
          rating = double.tryParse(avgEl.getAttribute('value') ?? '');
        }
      }

      results.add(Game(
        id: id,
        name: name,
        year: year,
        imageUrl: imageUrl,
        thumbnailUrl: thumbnail,
        rating: rating,
        itemType: item.getAttribute('subtype') ?? 'boardgame',
      ));
    }
    return results;
  }
}
