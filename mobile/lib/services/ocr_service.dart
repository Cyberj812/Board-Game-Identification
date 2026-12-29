import 'dart:io';
import 'dart:ui';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;

import 'title_extractor.dart';

class OcrScanResult {
  final String fullText;
  final List<OcrLine> lines;
  final List<TitleCandidate> titleCandidates;

  OcrScanResult({
    required this.fullText,
    required this.lines,
    required this.titleCandidates,
  });

  String get bestTitle =>
      titleCandidates.isNotEmpty ? titleCandidates.first.text : fullText;
}

class OcrService {
  TextRecognizer? _recognizer;
  bool _closed = false;

  TextRecognizer get _engine {
    _recognizer ??= TextRecognizer(script: TextRecognitionScript.latin);
    return _recognizer!;
  }

  Future<OcrScanResult> extract(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);
    final recognizedText = await _engine.processImage(inputImage);

    Size? imageSize;
    try {
      final bytes = await imageFile.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded != null) {
        imageSize = Size(decoded.width.toDouble(), decoded.height.toDouble());
      }
    } catch (_) {}

    final lines = <OcrLine>[];
    final buffer = StringBuffer();
    for (final block in recognizedText.blocks) {
      for (final line in block.lines) {
        buffer.writeln(line.text);
        final box = line.boundingBox;
        final area = box.width * box.height;
        final relTop = imageSize == null || imageSize.height == 0
            ? 0.3
            : (box.top / imageSize.height).clamp(0.0, 1.0);
        final relHeight = imageSize == null || imageSize.height == 0
            ? 0.05
            : (box.height / imageSize.height).clamp(0.0, 1.0);
        lines.add(OcrLine(
          text: line.text,
          area: area.toDouble(),
          relativeTop: relTop.toDouble(),
          relativeHeight: relHeight.toDouble(),
        ));
      }
    }

    final extracted = TitleExtractor.extract(lines);
    return OcrScanResult(
      fullText: buffer.toString().trim(),
      lines: lines,
      titleCandidates: extracted,
    );
  }

  Future<String> extractText(File imageFile) async {
    final result = await extract(imageFile);
    return result.fullText;
  }

  /// Average sampled color as 0xAARRGGBB.
  Future<int> extractDominantColorInt(File imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return 0xFF888888;

      final small = img.copyResize(decoded, width: 64);
      int r = 0, g = 0, b = 0, count = 0;
      const step = 4;

      for (int y = 0; y < small.height; y += step) {
        for (int x = 0; x < small.width; x += step) {
          final p = small.getPixel(x, y);
          r += p.r.toInt();
          g += p.g.toInt();
          b += p.b.toInt();
          count++;
        }
      }
      if (count == 0) return 0xFF888888;
      final avgR = (r / count).round().clamp(0, 255);
      final avgG = (g / count).round().clamp(0, 255);
      final avgB = (b / count).round().clamp(0, 255);
      return (0xFF << 24) | (avgR << 16) | (avgG << 8) | avgB;
    } catch (_) {
      return 0xFF888888;
    }
  }

  void dispose() {
    if (_closed) return;
    _closed = true;
    _recognizer?.close();
  }
}
