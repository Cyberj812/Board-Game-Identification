import 'package:board_game_snap/main.dart';
import 'package:board_game_snap/state/app_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('app boots to Scan with accessible primary actions', (tester) async {
    final controller = AppController();
    await tester.runAsync(() => controller.init(refreshNetwork: false));
    await tester.pumpWidget(BoardGameSnapApp(controller: controller));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Scan a game box'), findsOneWidget);
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('Game Night'), findsOneWidget);

    final scanButton = tester.getSize(find.widgetWithText(FilledButton, 'Scan a game box'));
    expect(scanButton.height, greaterThanOrEqualTo(48));
  });
}
