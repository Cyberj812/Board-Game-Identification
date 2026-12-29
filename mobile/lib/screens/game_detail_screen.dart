import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/game.dart';
import '../state/app_controller.dart';
import '../widgets/common.dart';
import 'house_rules_sheet.dart';

class GameDetailLoader extends StatefulWidget {
  const GameDetailLoader({super.key, required this.game});
  final Game game;

  @override
  State<GameDetailLoader> createState() => _GameDetailLoaderState();
}

class _GameDetailLoaderState extends State<GameDetailLoader> {
  Game? _game;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.read<AppController>();
    try {
      final loaded = await app.loadGame(widget.game);
      if (!mounted) return;
      setState(() {
        _game = loaded;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _game = app.applyLocalMeta(widget.game);
        _loading = false;
        _error = 'Could not refresh live details. Showing saved info.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.game.name)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return GameDetailScreen(game: _game ?? widget.game, banner: _error);
  }
}

class GameDetailScreen extends StatelessWidget {
  const GameDetailScreen({super.key, required this.game, this.banner});
  final Game game;
  final String? banner;

  Future<void> _launch(BuildContext context, String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open link.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final live = app.applyLocalMeta(game);
    final notes = app.houseRulesFor(live.id) ?? live.houseRules;

    return Scaffold(
      appBar: AppBar(title: Text(live.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (banner != null || live.fromCache)
            StatusBanner(
              icon: Icons.cloud_off,
              message: banner ?? 'Showing cached details. Connect to refresh from BGG.',
            ),
          if (live.imageUrl != null && live.imageUrl!.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: CachedNetworkImage(
                imageUrl: live.imageUrl!,
                height: 220,
                width: double.infinity,
                fit: BoxFit.contain,
                placeholder: (_, __) => const SizedBox(
                  height: 220,
                  child: Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (_, __, ___) => const SizedBox(
                  height: 160,
                  child: Icon(Icons.image_not_supported, size: 48),
                ),
              ),
            ),
          const SizedBox(height: 12),
          Text(live.name, style: Theme.of(context).textTheme.displaySmall),
          const SizedBox(height: 4),
          Text(
            [
              if (live.year.isNotEmpty) live.year,
              live.typeLabel,
            ].join(' · '),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _StatChip(label: 'Players', value: live.playerCount),
              _StatChip(label: 'Weight', value: live.weightString),
              _StatChip(label: 'Rating', value: live.ratingString),
              _StatChip(label: 'Rank', value: live.rankString),
              _StatChip(
                label: 'Time',
                value: live.playtime.isNotEmpty ? '${live.playtime} min' : '?',
              ),
            ],
          ),
          if (live.bestWithText.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(live.bestWithText, style: Theme.of(context).textTheme.titleSmall),
          ],
          const SizedBox(height: 16),
          Text('Your lists', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final list in app.lists)
                FilterChip(
                  label: Text(list.name),
                  selected: list.contains(live.id),
                  onSelected: (_) => app.toggleGameInList(list.id, live),
                ),
            ],
          ),
          const SizedBox(height: 16),
          PrimaryActionButton(
            icon: Icons.edit_note,
            label: notes == null || notes.isEmpty
                ? 'Add house rules & notes'
                : 'Edit house rules & notes',
            filled: false,
            onPressed: () => showHouseRulesSheet(context, live),
          ),
          if (notes != null && notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(notes),
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (live.description != null && live.description!.isNotEmpty) ...[
            Text('About', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              live.description!.length > 700
                  ? '${live.description!.substring(0, 700)}…'
                  : live.description!,
            ),
            const SizedBox(height: 16),
          ],
          Text('Expansions', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (live.expansions.isEmpty)
            const Text('No expansions listed.')
          else
            ...live.expansions.map(
              (e) => Card(
                child: ListTile(
                  title: Text(e.name),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GameDetailLoader(
                          game: Game(id: e.id, name: e.name, itemType: 'boardgameexpansion'),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          const SizedBox(height: 16),
          Text('How to play', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ..._videoLinks(live.name).map(
            (link) => Card(
              child: ListTile(
                leading: const Icon(Icons.play_circle_outline),
                title: Text(link.$1),
                subtitle: const Text('Opens YouTube search'),
                onTap: () => _launch(context, link.$2),
              ),
            ),
          ),
          const SizedBox(height: 8),
          PrimaryActionButton(
            icon: Icons.smart_toy_outlined,
            label: 'Copy AI strategy prompt',
            filled: false,
            onPressed: () async {
              final prompt = '''
You are a board game expert. Game: ${live.name}.

Give 6-8 specific, actionable strategy tips for a player who has played it a few times.
Focus on early game priorities, engines, interaction, endgame timing, and common mistakes.
''';
              await Clipboard.setData(ClipboardData(text: prompt));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Strategy prompt copied.')),
                );
              }
            },
          ),
          const SizedBox(height: 12),
          PrimaryActionButton(
            icon: Icons.open_in_new,
            label: 'Open on BoardGameGeek',
            filled: false,
            onPressed: () {
              final url = live.isManual
                  ? 'https://boardgamegeek.com/geeksearch.php?action=search&objecttype=boardgame&q=${Uri.encodeComponent(live.name)}'
                  : 'https://boardgamegeek.com/boardgame/${live.id}';
              _launch(context, url);
            },
          ),
        ],
      ),
    );
  }

  List<(String, String)> _videoLinks(String name) {
    final slug = name.toLowerCase().replaceAll(' ', '+');
    return [
      ('Watch It Played', 'https://www.youtube.com/results?search_query=how+to+play+$slug+%22watch+it+played%22'),
      ('Rules explained', 'https://www.youtube.com/results?search_query=$slug+rules+explained'),
    ];
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 88, minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(value, style: Theme.of(context).textTheme.titleMedium),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
