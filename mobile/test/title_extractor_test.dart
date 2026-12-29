import 'package:board_game_snap/services/title_extractor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('filters player counts, ages, playtime, and barcodes', () {
    expect(TitleExtractor.isNoise('2-4 Players'), isTrue);
    expect(TitleExtractor.isNoise('Ages 10+'), isTrue);
    expect(TitleExtractor.isNoise('60-90 min'), isTrue);
    expect(TitleExtractor.isNoise('123456789012'), isTrue);
    expect(TitleExtractor.isNoise('Wingspan'), isFalse);
  });

  test('prefers large upper-box titles over small noise lines', () {
    final candidates = TitleExtractor.extract([
      const OcrLine(text: '2-5 PLAYERS', area: 800, relativeTop: 0.82, relativeHeight: 0.03),
      const OcrLine(text: 'WINGSPAN', area: 24000, relativeTop: 0.18, relativeHeight: 0.12),
      const OcrLine(text: 'A game by Elizabeth Hargrave', area: 1200, relativeTop: 0.4, relativeHeight: 0.03),
      const OcrLine(text: '40-70 MIN', area: 700, relativeTop: 0.88, relativeHeight: 0.03),
    ]);
    expect(candidates, isNotEmpty);
    expect(candidates.first.text.toUpperCase(), contains('WINGSPAN'));
  });
}
