import 'package:board_game_snap/models/game.dart';
import 'package:board_game_snap/models/scan_record.dart';
import 'package:board_game_snap/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('migrates legacy collection and wishlist into built-in lists', () async {
    SharedPreferences.setMockInitialValues({
      'myCollection': [
        '{"id":"13","name":"Catan","year":"1995"}',
      ],
      'wishlist': [
        '{"id":"266192","name":"Wingspan","year":"2019"}',
      ],
    });
    final storage = StorageService();
    final lists = await storage.loadLists();
    expect(lists.firstWhere((l) => l.id == 'owned').games.single.name, 'Catan');
    expect(lists.firstWhere((l) => l.id == 'wishlist').games.single.name, 'Wingspan');
    expect(lists.any((l) => l.id == 'favorites'), isTrue);
  });

  test('persists scan history, cache, and house rules', () async {
    final storage = StorageService();
    await storage.saveHistory([
      ScanRecord(
        id: '1',
        timestamp: DateTime.utc(2026, 1, 2, 3, 4),
        ocrText: 'WINGSPAN',
        chosenTitle: 'Wingspan',
        game: Game(id: '266192', name: 'Wingspan'),
      ),
    ]);
    await storage.saveCache({
      '266192': Game(id: '266192', name: 'Wingspan', year: '2019'),
    });
    await storage.saveHouseRules({'266192': 'Use the swift-start variant.'});

    expect((await storage.loadHistory()).single.chosenTitle, 'Wingspan');
    expect((await storage.loadCache())['266192']!.year, '2019');
    expect((await storage.loadHouseRules())['266192'], contains('swift-start'));
  });
}
