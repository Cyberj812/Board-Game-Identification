import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/game.dart';
import '../state/app_controller.dart';
import 'home_shell.dart';

Future<void> showManualEntryFlow(BuildContext context, {String? initialName}) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ManualEntrySheet(initialName: initialName),
  );
}

class _ManualEntrySheet extends StatefulWidget {
  const _ManualEntrySheet({this.initialName});
  final String? initialName;

  @override
  State<_ManualEntrySheet> createState() => _ManualEntrySheetState();
}

class _ManualEntrySheetState extends State<_ManualEntrySheet> {
  late final TextEditingController _name;
  final _year = TextEditingController();
  final _desc = TextEditingController();
  String _listId = 'owned';
  bool _searching = false;
  List<Game> _bggHits = [];

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _year.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _searchBgg() async {
    final query = _name.text.trim();
    if (query.length < 2) return;
    setState(() => _searching = true);
    final app = context.read<AppController>();
    final result = await app.bgg.searchGames(query, limit: 8);
    if (!mounted) return;
    setState(() {
      _bggHits = result.games;
      _searching = false;
    });
  }

  Future<void> _addGame(Game game) async {
    final app = context.read<AppController>();
    await app.addGameToList(_listId, game);
    if (!mounted) return;
    Navigator.pop(context);
    openGameDetail(context, game);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add a game', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            const Text('Search BoardGameGeek, or create a custom entry without a photo.'),
            const SizedBox(height: 12),
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Game name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _year,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Year (optional)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _desc,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Notes (optional)'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _listId,
              decoration: const InputDecoration(labelText: 'Add to list'),
              items: [
                for (final list in app.lists)
                  DropdownMenuItem(value: list.id, child: Text(list.name)),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _listId = v);
              },
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _searching ? null : _searchBgg,
                icon: const Icon(Icons.search),
                label: Text(_searching ? 'Searching BGG…' : 'Search BGG'),
              ),
            ),
            if (_bggHits.isNotEmpty) ...[
              const SizedBox(height: 12),
              ..._bggHits.map(
                (g) => ListTile(
                  title: Text(g.name),
                  subtitle: Text([
                    if (g.year.isNotEmpty) g.year,
                    g.typeLabel,
                  ].join(' · ')),
                  trailing: const Icon(Icons.add),
                  onTap: () => _addGame(g),
                ),
              ),
            ],
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  final name = _name.text.trim();
                  if (name.isEmpty) return;
                  final game = Game(
                    id: 'manual_${DateTime.now().millisecondsSinceEpoch}',
                    name: name,
                    year: _year.text.trim(),
                    description: _desc.text.trim().isEmpty ? null : _desc.text.trim(),
                  );
                  await _addGame(game);
                },
                icon: const Icon(Icons.edit),
                label: const Text('Save custom entry'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
