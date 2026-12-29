class Game {
  final String id;
  final String name;
  final String year;
  final int minPlayers;
  final int maxPlayers;
  final String playtime;
  final String minAge;
  final double? weight;
  final int? rank;
  final double? rating;
  final String? imageUrl;
  final String? thumbnailUrl;
  final String? description;
  final List<String> categories;
  final List<String> mechanics;
  final List<Expansion> expansions;
  final List<DigitalPlatform> digitalPlatforms;
  List<PlayLog> playLogs;
  String? houseRules;
  int? boxColor;
  final List<int> bestPlayerCounts;
  final String itemType;
  final List<String> alternateNames;
  final bool fromCache;

  Game({
    required this.id,
    required this.name,
    this.year = '',
    this.minPlayers = 0,
    this.maxPlayers = 0,
    this.playtime = '',
    this.minAge = '',
    this.weight,
    this.rank,
    this.rating,
    this.imageUrl,
    this.thumbnailUrl,
    this.description,
    this.categories = const [],
    this.mechanics = const [],
    this.expansions = const [],
    this.digitalPlatforms = const [],
    List<PlayLog>? playLogs,
    this.houseRules,
    this.boxColor,
    this.bestPlayerCounts = const [],
    this.itemType = 'boardgame',
    this.alternateNames = const [],
    this.fromCache = false,
  }) : playLogs = playLogs ?? [];

  bool get isManual => id.startsWith('manual_');
  bool get isExpansion =>
      itemType == 'boardgameexpansion' ||
      name.toLowerCase().contains('expansion');

  String? get displayImage {
    if (thumbnailUrl != null && thumbnailUrl!.isNotEmpty) return thumbnailUrl;
    if (imageUrl != null && imageUrl!.isNotEmpty) return imageUrl;
    return null;
  }

  void addPlay(PlayLog log) {
    playLogs.add(log);
  }

  int get playCount => playLogs.length;

  DateTime? get lastPlayed => playLogs.isNotEmpty
      ? playLogs.map((p) => p.date).reduce((a, b) => a.isAfter(b) ? a : b)
      : null;

  double? get averageRating {
    if (playLogs.isEmpty) return null;
    final rated = playLogs.where((p) => p.rating != null).map((p) => p.rating!);
    if (rated.isEmpty) return null;
    return rated.reduce((a, b) => a + b) / rated.length;
  }

  String get playerCount {
    if (minPlayers == 0 && maxPlayers == 0) return '?';
    if (minPlayers == maxPlayers) return '$minPlayers';
    return '$minPlayers–$maxPlayers';
  }

  String get weightString =>
      weight != null ? '${weight!.toStringAsFixed(1)}/5' : '?';
  String get rankString => rank != null ? '#$rank' : 'Unranked';
  String get ratingString => rating != null ? rating!.toStringAsFixed(1) : 'Unrated';

  String get typeLabel {
    switch (itemType) {
      case 'boardgameexpansion':
        return 'Expansion';
      case 'boardgameaccessory':
        return 'Accessory';
      default:
        return 'Base game';
    }
  }

  String get bestWithText {
    if (bestPlayerCounts.isNotEmpty) {
      final s = bestPlayerCounts.take(3).join(', ');
      return 'Best with $s player${bestPlayerCounts.length > 1 ? "s" : ""}';
    }
    if (minPlayers > 0) {
      final range = (maxPlayers > 0 && maxPlayers != minPlayers)
          ? '$minPlayers–$maxPlayers'
          : '$minPlayers';
      return 'Best with $range players';
    }
    return '';
  }

  Game copyWith({
    String? id,
    String? name,
    String? year,
    int? minPlayers,
    int? maxPlayers,
    String? playtime,
    String? minAge,
    double? weight,
    int? rank,
    double? rating,
    String? imageUrl,
    String? thumbnailUrl,
    String? description,
    List<String>? categories,
    List<String>? mechanics,
    List<Expansion>? expansions,
    List<DigitalPlatform>? digitalPlatforms,
    List<PlayLog>? playLogs,
    String? houseRules,
    int? boxColor,
    List<int>? bestPlayerCounts,
    String? itemType,
    List<String>? alternateNames,
    bool? fromCache,
    bool clearHouseRules = false,
  }) {
    return Game(
      id: id ?? this.id,
      name: name ?? this.name,
      year: year ?? this.year,
      minPlayers: minPlayers ?? this.minPlayers,
      maxPlayers: maxPlayers ?? this.maxPlayers,
      playtime: playtime ?? this.playtime,
      minAge: minAge ?? this.minAge,
      weight: weight ?? this.weight,
      rank: rank ?? this.rank,
      rating: rating ?? this.rating,
      imageUrl: imageUrl ?? this.imageUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      description: description ?? this.description,
      categories: categories ?? this.categories,
      mechanics: mechanics ?? this.mechanics,
      expansions: expansions ?? this.expansions,
      digitalPlatforms: digitalPlatforms ?? this.digitalPlatforms,
      playLogs: playLogs ?? List<PlayLog>.from(this.playLogs),
      houseRules: clearHouseRules ? null : (houseRules ?? this.houseRules),
      boxColor: boxColor ?? this.boxColor,
      bestPlayerCounts: bestPlayerCounts ?? this.bestPlayerCounts,
      itemType: itemType ?? this.itemType,
      alternateNames: alternateNames ?? this.alternateNames,
      fromCache: fromCache ?? this.fromCache,
    );
  }

  Game mergeDetails(Game other) {
    return copyWith(
      name: other.name.isNotEmpty ? other.name : name,
      year: other.year.isNotEmpty ? other.year : year,
      minPlayers: other.minPlayers > 0 ? other.minPlayers : minPlayers,
      maxPlayers: other.maxPlayers > 0 ? other.maxPlayers : maxPlayers,
      playtime: other.playtime.isNotEmpty ? other.playtime : playtime,
      minAge: other.minAge.isNotEmpty ? other.minAge : minAge,
      weight: other.weight ?? weight,
      rank: other.rank ?? rank,
      rating: other.rating ?? rating,
      imageUrl: other.imageUrl ?? imageUrl,
      thumbnailUrl: other.thumbnailUrl ?? thumbnailUrl,
      description: other.description ?? description,
      categories: other.categories.isNotEmpty ? other.categories : categories,
      mechanics: other.mechanics.isNotEmpty ? other.mechanics : mechanics,
      expansions: other.expansions.isNotEmpty ? other.expansions : expansions,
      digitalPlatforms: other.digitalPlatforms.isNotEmpty
          ? other.digitalPlatforms
          : digitalPlatforms,
      bestPlayerCounts: other.bestPlayerCounts.isNotEmpty
          ? other.bestPlayerCounts
          : bestPlayerCounts,
      itemType: other.itemType.isNotEmpty ? other.itemType : itemType,
      alternateNames:
          other.alternateNames.isNotEmpty ? other.alternateNames : alternateNames,
      houseRules: houseRules ?? other.houseRules,
      boxColor: boxColor ?? other.boxColor,
      playLogs: playLogs.isNotEmpty ? playLogs : other.playLogs,
      fromCache: other.fromCache,
    );
  }

  factory Game.fromJson(Map<String, dynamic> json) {
    int asInt(dynamic v, [int fallback = 0]) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse('$v') ?? fallback;
    }

    double? asDouble(dynamic v) {
      if (v == null) return null;
      if (v is num) return v.toDouble();
      return double.tryParse('$v');
    }

    return Game(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? 'Unknown'}',
      year: '${json['year'] ?? ''}',
      minPlayers: asInt(json['min_players']),
      maxPlayers: asInt(json['max_players']),
      playtime: '${json['playtime'] ?? ''}',
      minAge: '${json['min_age'] ?? ''}',
      weight: asDouble(json['weight']),
      rank: json['rank'] == null ? null : asInt(json['rank']),
      rating: asDouble(json['rating']),
      imageUrl: json['image'] as String?,
      thumbnailUrl: json['thumbnail'] as String?,
      description: json['description'] as String?,
      categories: List<String>.from(json['categories'] ?? const []),
      mechanics: List<String>.from(json['mechanics'] ?? const []),
      expansions: (json['expansions'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Expansion.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      digitalPlatforms: (json['digital_platforms'] as List? ?? const [])
          .whereType<Map>()
          .map((d) => DigitalPlatform.fromJson(Map<String, dynamic>.from(d)))
          .toList(),
      playLogs: (json['play_logs'] as List? ?? const [])
          .whereType<Map>()
          .map((p) => PlayLog.fromJson(Map<String, dynamic>.from(p)))
          .toList(),
      houseRules: json['house_rules'] as String?,
      boxColor: json['box_color'] is int
          ? json['box_color'] as int
          : int.tryParse('${json['box_color'] ?? ''}'),
      bestPlayerCounts: (json['best_player_counts'] as List? ?? const [])
          .map((e) => asInt(e))
          .toList(),
      itemType: '${json['item_type'] ?? 'boardgame'}',
      alternateNames: List<String>.from(json['alternate_names'] ?? const []),
      fromCache: json['from_cache'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'year': year,
        'min_players': minPlayers,
        'max_players': maxPlayers,
        'playtime': playtime,
        'min_age': minAge,
        'weight': weight,
        'rank': rank,
        'rating': rating,
        'image': imageUrl,
        'thumbnail': thumbnailUrl,
        'description': description,
        'categories': categories,
        'mechanics': mechanics,
        'expansions': expansions.map((e) => e.toJson()).toList(),
        'digital_platforms': digitalPlatforms.map((d) => d.toJson()).toList(),
        'play_logs': playLogs.map((p) => p.toJson()).toList(),
        'house_rules': houseRules,
        'box_color': boxColor,
        'best_player_counts': bestPlayerCounts,
        'item_type': itemType,
        'alternate_names': alternateNames,
        'from_cache': fromCache,
      };
}

class Expansion {
  final String id;
  final String name;

  Expansion({required this.id, required this.name});

  factory Expansion.fromJson(Map<String, dynamic> json) =>
      Expansion(id: '${json['id'] ?? ''}', name: '${json['name'] ?? ''}');

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

class DigitalPlatform {
  final String name;
  final String? url;

  DigitalPlatform({required this.name, this.url});

  factory DigitalPlatform.fromJson(Map<String, dynamic> json) =>
      DigitalPlatform(name: '${json['name'] ?? ''}', url: json['url'] as String?);

  Map<String, dynamic> toJson() => {
        'name': name,
        'url': url,
      };
}

class PlayLog {
  final DateTime date;
  final int players;
  final double? rating;
  final String? notes;
  final String? photoPath;

  PlayLog({
    required this.date,
    required this.players,
    this.rating,
    this.notes,
    this.photoPath,
  });

  factory PlayLog.fromJson(Map<String, dynamic> json) => PlayLog(
        date: DateTime.tryParse('${json['date'] ?? ''}') ?? DateTime.now(),
        players: json['players'] is int
            ? json['players'] as int
            : int.tryParse('${json['players'] ?? 0}') ?? 0,
        rating: json['rating'] is num
            ? (json['rating'] as num).toDouble()
            : double.tryParse('${json['rating'] ?? ''}'),
        notes: json['notes'] as String?,
        photoPath: json['photo_path'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'players': players,
        'rating': rating,
        'notes': notes,
        'photo_path': photoPath,
      };
}

class Rulebook {
  final String id;
  final String gameId;
  final String gameName;
  final String title;
  final String? url;
  final String? localPath;
  final String? extractedText;
  final DateTime addedDate;

  Rulebook({
    required this.id,
    required this.gameId,
    required this.gameName,
    required this.title,
    this.url,
    this.localPath,
    this.extractedText,
    DateTime? addedDate,
  }) : addedDate = addedDate ?? DateTime.now();

  factory Rulebook.fromJson(Map<String, dynamic> json) {
    return Rulebook(
      id: '${json['id'] ?? ''}',
      gameId: '${json['gameId'] ?? ''}',
      gameName: '${json['gameName'] ?? ''}',
      title: '${json['title'] ?? 'Untitled Rulebook'}',
      url: json['url'] as String?,
      localPath: json['localPath'] as String?,
      extractedText: json['extractedText'] as String?,
      addedDate: json['addedDate'] != null
          ? DateTime.tryParse('${json['addedDate']}')
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'gameId': gameId,
        'gameName': gameName,
        'title': title,
        'url': url,
        'localPath': localPath,
        'extractedText': extractedText,
        'addedDate': addedDate.toIso8601String(),
      };
}
