import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/game.dart';
import '../state/app_controller.dart';
import '../widgets/common.dart';
import 'dice_screen.dart';
import 'house_rules_sheet.dart';
import 'score_tracker_screen.dart';
import 'turn_timer_screen.dart';

class GameNightScreen extends StatelessWidget {
  const GameNightScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text('Tools for the table', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        const Text('Timers, scores, dice, and house rules stay on this device.'),
        const SizedBox(height: 16),
        _ToolCard(
          icon: Icons.timer_outlined,
          title: 'Turn tracker & timer',
          subtitle: 'Player order, per-turn clocks, and a game timer.',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const TurnTimerScreen()),
          ),
        ),
        _ToolCard(
          icon: Icons.scoreboard_outlined,
          title: 'Score tracker',
          subtitle: 'Quick +/- scoring, rounds, and a new-game reset.',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ScoreTrackerScreen()),
          ),
        ),
        _ToolCard(
          icon: Icons.casino_outlined,
          title: 'Dice roller',
          subtitle: 'd4 through d100 with a running total.',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DiceScreen()),
          ),
        ),
        const SizedBox(height: 16),
        Text('House rules', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (app.owned.games.isEmpty && app.houseRules.isEmpty)
          const EmptyState(
            icon: Icons.edit_note,
            title: 'No notes yet',
            message: 'Open a game and add house rules. They will show up here for game night.',
          )
        else ...[
          for (final entry in app.houseRules.entries)
            Card(
              child: ListTile(
                title: Text(_gameName(app, entry.key)),
                subtitle: Text(entry.value, maxLines: 3, overflow: TextOverflow.ellipsis),
                trailing: const Icon(Icons.edit_note),
                onTap: () {
                  Game? found;
                  for (final g in app.allKnownGames) {
                    if (g.id == entry.key) {
                      found = g;
                      break;
                    }
                  }
                  showHouseRulesSheet(
                    context,
                    app.applyLocalMeta(found ?? Game(id: entry.key, name: _gameName(app, entry.key))),
                  );
                },
              ),
            ),
          for (final game in app.owned.games.where((g) => !app.houseRules.containsKey(g.id)).take(8))
            Card(
              child: ListTile(
                title: Text(game.name),
                subtitle: const Text('Add house rules for this game'),
                trailing: const Icon(Icons.add),
                onTap: () => showHouseRulesSheet(context, game),
              ),
            ),
        ],
      ],
    );
  }

  String _gameName(AppController app, String id) {
    for (final g in app.allKnownGames) {
      if (g.id == id) return g.name;
    }
    return 'Game $id';
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, size: 32),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
