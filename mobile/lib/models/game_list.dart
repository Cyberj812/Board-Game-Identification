import 'game.dart';

class GameList {
  final String id;
  final String name;
  final bool builtIn;
  final List<Game> games;

  GameList({
    required this.id,
    required this.name,
    this.builtIn = false,
    List<Game>? games,
  }) : games = games ?? [];

  bool contains(String gameId) => games.any((g) => g.id == gameId);

  GameList copyWith({String? name, List<Game>? games}) {
    return GameList(
      id: id,
      name: name ?? this.name,
      builtIn: builtIn,
      games: games ?? List<Game>.from(this.games),
    );
  }

  factory GameList.fromJson(Map<String, dynamic> json) {
    return GameList(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? 'List'}',
      builtIn: json['built_in'] == true,
      games: (json['games'] as List? ?? const [])
          .whereType<Map>()
          .map((g) => Game.fromJson(Map<String, dynamic>.from(g)))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'built_in': builtIn,
        'games': games.map((g) => g.toJson()).toList(),
      };

  static List<GameList> defaults() => [
        GameList(id: 'owned', name: 'Owned', builtIn: true),
        GameList(id: 'wishlist', name: 'Wishlist', builtIn: true),
        GameList(id: 'favorites', name: 'Favorites', builtIn: true),
      ];
}
