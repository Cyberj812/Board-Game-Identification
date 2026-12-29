import 'game.dart';

class ScanRecord {
  final String id;
  final DateTime timestamp;
  final String ocrText;
  final String? chosenTitle;
  final Game? game;
  final String? imagePath;

  ScanRecord({
    required this.id,
    required this.timestamp,
    required this.ocrText,
    this.chosenTitle,
    this.game,
    this.imagePath,
  });

  factory ScanRecord.fromJson(Map<String, dynamic> json) {
    return ScanRecord(
      id: '${json['id'] ?? ''}',
      timestamp: DateTime.tryParse('${json['timestamp'] ?? ''}') ?? DateTime.now(),
      ocrText: '${json['ocr_text'] ?? ''}',
      chosenTitle: json['chosen_title'] as String?,
      game: json['game'] is Map
          ? Game.fromJson(Map<String, dynamic>.from(json['game'] as Map))
          : null,
      imagePath: json['image_path'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'ocr_text': ocrText,
        'chosen_title': chosenTitle,
        'game': game?.toJson(),
        'image_path': imagePath,
      };
}
