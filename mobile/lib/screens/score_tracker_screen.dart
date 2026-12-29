import 'package:flutter/material.dart';

class ScorePlayer {
  ScorePlayer({required this.id, required this.name, required this.color});
  final String id;
  String name;
  Color color;
  int score = 0;
  final List<int> rounds = [];
}

class ScoreTrackerScreen extends StatefulWidget {
  const ScoreTrackerScreen({super.key});

  @override
  State<ScoreTrackerScreen> createState() => _ScoreTrackerScreenState();
}

class _ScoreTrackerScreenState extends State<ScoreTrackerScreen> {
  final List<ScorePlayer> _players = [];
  bool _roundMode = false;
  int _round = 1;

  static const _palette = [
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.teal,
    Colors.pink,
  ];

  Future<void> _addPlayer() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Add player'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, ctrl.text), child: const Text('Add')),
        ],
      ),
    );
    ctrl.dispose();
    if (name != null && name.trim().isNotEmpty) {
      setState(() {
        _players.add(ScorePlayer(
          id: 's${DateTime.now().millisecondsSinceEpoch}',
          name: name.trim(),
          color: _palette[_players.length % _palette.length],
        ));
      });
    }
  }

  void _change(ScorePlayer player, int delta) {
    setState(() => player.score += delta);
  }

  void _commitRound() {
    setState(() {
      for (final p in _players) {
        p.rounds.add(p.score);
      }
      _round++;
    });
  }

  void _reset({required bool newGame}) {
    setState(() {
      for (final p in _players) {
        p.score = 0;
        if (newGame) p.rounds.clear();
      }
      if (newGame) _round = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Score tracker'),
        actions: [
          IconButton(
            tooltip: _roundMode ? 'Running totals' : 'Round mode',
            onPressed: () => setState(() => _roundMode = !_roundMode),
            icon: Icon(_roundMode ? Icons.functions : Icons.view_week),
          ),
        ],
      ),
      body: _players.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.scoreboard_outlined, size: 56),
                    const SizedBox(height: 12),
                    const Text('Add players to start scoring.'),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _addPlayer,
                      icon: const Icon(Icons.person_add),
                      label: const Text('Add player'),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                if (_roundMode)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text('Round $_round', style: Theme.of(context).textTheme.titleLarge),
                  ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    itemCount: _players.length,
                    itemBuilder: (context, i) {
                      final p = _players[i];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(backgroundColor: p.color, radius: 12),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(p.name, style: Theme.of(context).textTheme.titleMedium),
                                  ),
                                  IconButton(
                                    tooltip: 'Remove ${p.name}',
                                    onPressed: () => setState(() => _players.removeAt(i)),
                                    icon: const Icon(Icons.close),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  _ScoreButton(
                                    label: '−',
                                    onPressed: () => _change(p, -1),
                                  ),
                                  Expanded(
                                    child: Text(
                                      '${p.score}',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context).textTheme.displaySmall,
                                    ),
                                  ),
                                  _ScoreButton(
                                    label: '+',
                                    onPressed: () => _change(p, 1),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                children: [
                                  for (final n in [5, 10])
                                    OutlinedButton(
                                      onPressed: () => _change(p, n),
                                      child: Text('+$n'),
                                    ),
                                ],
                              ),
                              if (_roundMode && p.rounds.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    'Rounds: ${p.rounds.join(' · ')}',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _addPlayer,
                                child: const Text('Add player'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _reset(newGame: false),
                                child: const Text('Reset scores'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            if (_roundMode)
                              Expanded(
                                child: FilledButton(
                                  onPressed: _commitRound,
                                  child: const Text('Save round'),
                                ),
                              ),
                            if (_roundMode) const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.tonal(
                                onPressed: () => _reset(newGame: true),
                                child: const Text('New game'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _ScoreButton extends StatelessWidget {
  const _ScoreButton({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 72,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size(72, 72),
          textStyle: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        child: Text(label),
      ),
    );
  }
}
