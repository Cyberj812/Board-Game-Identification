import 'dart:async';

import 'package:flutter/material.dart';

class TurnPlayer {
  TurnPlayer({required this.id, required this.name});
  final String id;
  String name;
  int turnSeconds = 0;
  int totalSeconds = 0;
}

class TurnTimerScreen extends StatefulWidget {
  const TurnTimerScreen({super.key});

  @override
  State<TurnTimerScreen> createState() => _TurnTimerScreenState();
}

class _TurnTimerScreenState extends State<TurnTimerScreen> {
  final List<TurnPlayer> _players = [
    TurnPlayer(id: 'p1', name: 'Player 1'),
    TurnPlayer(id: 'p2', name: 'Player 2'),
  ];
  int _current = 0;
  bool _running = false;
  int _gameSeconds = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggle() {
    if (_players.isEmpty) return;
    setState(() => _running = !_running);
    if (_running) {
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || _players.isEmpty) return;
        setState(() {
          _gameSeconds++;
          _players[_current].turnSeconds++;
          _players[_current].totalSeconds++;
        });
      });
    } else {
      _timer?.cancel();
    }
  }

  void _next() {
    if (_players.isEmpty) return;
    setState(() {
      _players[_current].turnSeconds = 0;
      _current = (_current + 1) % _players.length;
    });
  }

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
        _players.add(TurnPlayer(
          id: 'p${DateTime.now().millisecondsSinceEpoch}',
          name: name.trim(),
        ));
      });
    }
  }

  String _fmt(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final current = _players.isEmpty ? null : _players[_current];
    return Scaffold(
      appBar: AppBar(title: const Text('Turn tracker')),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text('Game time ${_fmt(_gameSeconds)}', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text(
                      current == null ? 'Add players to start' : current.name,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    Text(
                      current == null ? '00:00' : _fmt(current.turnSeconds),
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ReorderableListView.builder(
                itemCount: _players.length,
                onReorderItem: (oldIndex, newIndex) {
                  setState(() {
                    final item = _players.removeAt(oldIndex);
                    _players.insert(newIndex, item);
                    if (_current == oldIndex) {
                      _current = newIndex;
                    } else if (oldIndex < _current && newIndex >= _current) {
                      _current -= 1;
                    } else if (oldIndex > _current && newIndex <= _current) {
                      _current += 1;
                    }
                  });
                },
                itemBuilder: (context, i) {
                  final p = _players[i];
                  final active = i == _current;
                  return Card(
                    key: ValueKey(p.id),
                    color: active ? Theme.of(context).colorScheme.secondaryContainer : null,
                    child: ListTile(
                      leading: CircleAvatar(child: Text('${i + 1}')),
                      title: Text(p.name),
                      subtitle: Text('Total ${_fmt(p.totalSeconds)}'),
                      trailing: IconButton(
                        tooltip: 'Remove ${p.name}',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          setState(() {
                            _players.removeAt(i);
                            if (_players.isEmpty) {
                              _current = 0;
                              _running = false;
                              _timer?.cancel();
                            } else if (_current >= _players.length) {
                              _current = 0;
                            }
                          });
                        },
                      ),
                      onTap: () => setState(() => _current = i),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _addPlayer,
                    icon: const Icon(Icons.person_add),
                    label: const Text('Add player'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _players.isEmpty ? null : _toggle,
                    icon: Icon(_running ? Icons.pause : Icons.play_arrow),
                    label: Text(_running ? 'Pause' : 'Resume'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: _players.isEmpty ? null : _next,
                icon: const Icon(Icons.skip_next),
                label: const Text('Next player'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(60)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
