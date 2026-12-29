import 'package:board_game_snap/services/bgg_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const searchXml = '''
<items>
  <item type="boardgameexpansion" id="231">
    <name type="primary" value="Catan: Seafarers"/>
    <yearpublished value="1997"/>
  </item>
  <item type="boardgame" id="13">
    <name type="primary" value="Catan"/>
    <yearpublished value="1995"/>
  </item>
</items>
''';

  test('search ranks the base game above expansions', () async {
    final client = MockClient((request) async {
      expect(request.url.path, contains('/search'));
      expect(request.headers['Authorization'], isNull);
      return http.Response(searchXml, 200);
    });
    final bgg = BggService(client: client, timeout: const Duration(seconds: 2));
    final result = await bgg.searchGames('Catan');
    expect(result.ok, isTrue);
    expect(result.games.first.id, '13');
  });

  test('retries queued 202 responses then succeeds', () async {
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      if (calls == 1) return http.Response('queued', 202);
      return http.Response(searchXml, 200);
    });
    final bgg = BggService(client: client, timeout: const Duration(seconds: 2));
    final result = await bgg.searchGames('Catan');
    expect(calls, greaterThanOrEqualTo(2));
    expect(result.games, isNotEmpty);
  });

  test('reports offline failures without throwing', () async {
    final client = MockClient((request) async {
      throw Exception('socket');
    });
    final bgg = BggService(client: client, timeout: const Duration(milliseconds: 200));
    final result = await bgg.searchGames('Wingspan');
    expect(result.ok, isFalse);
    expect(result.failure, BggFailureKind.offline);
    expect(result.games, isEmpty);
  });

  test('sends bearer token when configured and still works if omitted', () async {
    final seen = <String?>[];
    final client = MockClient((request) async {
      seen.add(request.headers['Authorization']);
      return http.Response(searchXml, 200);
    });
    await BggService(client: client, token: 'abc123').searchGames('Catan');
    await BggService(client: client).searchGames('Catan');
    expect(seen.first, 'Bearer abc123');
    expect(seen.last, isNull);
  });
}
