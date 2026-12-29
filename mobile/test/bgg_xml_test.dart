import 'package:board_game_snap/services/bgg_xml.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses search XML including expansions, years, and entities', () {
    const xml = '''
<?xml version="1.0" encoding="utf-8"?>
<items total="3">
  <item type="boardgame" id="13">
    <name type="primary" value="Catan"/>
    <name type="alternate" value="The Settlers of Catan"/>
    <yearpublished value="1995"/>
  </item>
  <item type="boardgameexpansion" id="231">
    <name type="primary" value="Catan: Seafarers"/>
    <yearpublished value="1997"/>
  </item>
  <item type="boardgame" id="42">
    <name type="primary" value="Dune: Imperium &amp; Ix"/>
    <yearpublished value="2020"/>
  </item>
</items>
''';
    final games = BggXml.parseSearch(xml);
    expect(games, hasLength(3));
    expect(games[0].name, 'Catan');
    expect(games[0].alternateNames, contains('The Settlers of Catan'));
    expect(games[1].itemType, 'boardgameexpansion');
    expect(games[2].name, 'Dune: Imperium & Ix');
  });

  test('returns empty list for HTML error pages and blank bodies', () {
    expect(BggXml.parseSearch(''), isEmpty);
    expect(BggXml.parseSearch('<html><body>Nope</body></html>'), isEmpty);
    expect(BggXml.looksLikeHtml('<!DOCTYPE html><html></html>'), isTrue);
  });

  test('parses thing details, ranks, and inbound expansions', () {
    const xml = '''
<items>
  <item type="boardgame" id="266192">
    <thumbnail>https://example.com/thumb.jpg</thumbnail>
    <image>https://example.com/image.jpg</image>
    <name type="primary" value="Wingspan"/>
    <yearpublished value="2019"/>
    <minplayers value="1"/>
    <maxplayers value="5"/>
    <playingtime value="70"/>
    <minage value="10"/>
    <link type="boardgamecategory" id="1" value="Animals"/>
    <link type="boardgamemechanic" id="2" value="Engine Building"/>
    <link type="boardgameexpansion" id="290448" value="Wingspan: European Expansion" inbound="true"/>
    <statistics>
      <ratings>
        <average value="8.1"/>
        <averageweight value="2.4"/>
        <ranks>
          <rank type="subtype" name="boardgame" value="40"/>
        </ranks>
      </ratings>
    </statistics>
  </item>
</items>
''';
    final game = BggXml.parseThingDocument(xml);
    expect(game, isNotNull);
    expect(game!.name, 'Wingspan');
    expect(game.minPlayers, 1);
    expect(game.maxPlayers, 5);
    expect(game.rank, 40);
    expect(game.weight, 2.4);
    expect(game.thumbnailUrl, contains('thumb'));
    expect(game.expansions.single.name, contains('European'));
  });

  test('parses hotness and collection payloads', () {
    const hot = '''
<items>
  <item id="13" rank="1">
    <thumbnail value="https://example.com/catan.jpg"/>
    <name value="Catan"/>
    <yearpublished value="1995"/>
  </item>
</items>
''';
    expect(BggXml.parseHotness(hot).single.name, 'Catan');

    const collection = '''
<items>
  <item objectid="9209" subtype="boardgame">
    <name>Ticket to Ride</name>
    <yearpublished>2004</yearpublished>
    <thumbnail>https://example.com/ttr.jpg</thumbnail>
  </item>
</items>
''';
    expect(BggXml.parseCollection(collection).single.id, '9209');
  });
}
