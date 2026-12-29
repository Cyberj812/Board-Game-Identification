import 'package:board_game_snap/models/game.dart';
import 'package:board_game_snap/services/search_ranker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final catan = Game(id: '13', name: 'Catan', year: '1995', itemType: 'boardgame');
  final seafarers = Game(
    id: '231',
    name: 'Catan: Seafarers',
    year: '1997',
    itemType: 'boardgameexpansion',
  );
  final promo = Game(
    id: '999',
    name: 'Catan Promo Card',
    year: '2010',
    itemType: 'boardgameexpansion',
  );
  final cities = Game(
    id: '926',
    name: 'Catan: Cities & Knights',
    year: '1998',
    itemType: 'boardgameexpansion',
  );
  final wingspan = Game(id: '266192', name: 'Wingspan', year: '2019');
  final brass = Game(id: '224517', name: 'Brass: Birmingham', year: '2018');

  test('exact and prefix matches outrank loose hits', () {
    final ranked = SearchRanker.rank('Catan', [promo, seafarers, catan, cities]);
    expect(ranked.first.id, '13');
  });

  test('base games beat expansions unless the query asks for one', () {
    final ranked = SearchRanker.rank('catan', [seafarers, cities, catan]);
    expect(ranked.first.name, 'Catan');

    final expansionQuery = SearchRanker.rank('Catan Seafarers', [catan, seafarers, cities]);
    expect(expansionQuery.first.id, '231');
  });

  test('punctuation and articles do not block a match', () {
    expect(SearchRanker.score('brass birmingham', brass), greaterThan(700));
    expect(
      SearchRanker.score('castles of burgundy', Game(id: '1', name: 'The Castles of Burgundy')),
      greaterThan(900),
    );
  });

  test('minor typos still rank the intended title', () {
    final ranked = SearchRanker.rank('wingzpan', [
      Game(id: '1', name: 'Windward'),
      wingspan,
    ]);
    expect(ranked.first.id, '266192');
  });

  test('local matches ignore unrelated saved games', () {
    final hits = SearchRanker.localMatches('wingspan', [catan, wingspan, brass]);
    expect(hits.map((g) => g.id), contains('266192'));
    expect(hits.map((g) => g.id), isNot(contains('13')));
  });
}
