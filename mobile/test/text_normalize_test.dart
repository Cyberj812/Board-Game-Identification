import 'package:board_game_snap/services/text_normalize.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('decodes HTML entities used by BGG names', () {
    expect(TextNormalize.decodeHtmlEntities('Ticket to Ride: Europe'), 'Ticket to Ride: Europe');
    expect(TextNormalize.decodeHtmlEntities('Dune: Imperium &amp; Ix'), 'Dune: Imperium & Ix');
    expect(TextNormalize.decodeHtmlEntities('Caf&#233;'), 'Café');
  });

  test('normalizes punctuation, case, articles, and diacritics', () {
    expect(TextNormalize.normalize('The Castles of Burgundy'), 'castles of burgundy');
    expect(TextNormalize.normalize('Brass: Birmingham'), 'brass birmingham');
    expect(TextNormalize.normalize('Ticket-to-Ride'), 'ticket to ride');
    expect(TextNormalize.normalize('Café'), 'cafe');
    expect(TextNormalize.normalize('  WINGSPAN  '), 'wingspan');
  });

  test('similarity catches minor typos', () {
    expect(TextNormalize.similarity('Wingspan', 'Wingzpan'), greaterThan(0.8));
    expect(TextNormalize.levenshtein('catan', 'catan'), 0);
  });
}
