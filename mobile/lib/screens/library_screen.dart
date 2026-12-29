import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'dart:convert';

import '../state/app_controller.dart';
import '../widgets/common.dart';
import 'home_shell.dart';
import 'manual_entry.dart';
import 'settings_sheet.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _listId = 'owned';
  String _filter = '';

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final list = app.lists.firstWhere(
      (l) => l.id == _listId,
      orElse: () => app.lists.first,
    );
    final games = list.games.where((g) {
      if (_filter.trim().isEmpty) return true;
      return g.name.toLowerCase().contains(_filter.toLowerCase());
    }).toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final item in app.lists)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('${item.name} (${item.games.length})'),
                      selected: item.id == list.id,
                      onSelected: (_) => setState(() => _listId = item.id),
                    ),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.add, size: 18),
                  label: const Text('New list'),
                  onPressed: () => _createList(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            decoration: const InputDecoration(
              hintText: 'Filter this list',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _filter = v),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => showManualEntryFlow(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Add game'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Import BGG collection',
                onPressed: () => _importBgg(context),
                icon: const Icon(Icons.download),
              ),
              IconButton(
                tooltip: 'Share owned list',
                onPressed: () => _shareOwned(context),
                icon: const Icon(Icons.qr_code_2),
              ),
              if (!list.builtIn)
                IconButton(
                  tooltip: 'Delete list',
                  onPressed: () => app.deleteList(list.id),
                  icon: const Icon(Icons.delete_outline),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: games.isEmpty
                ? EmptyState(
                    icon: Icons.library_books_outlined,
                    title: '${list.name} is empty',
                    message: 'Scan a box, search BGG, or add a custom entry.',
                    action: FilledButton(
                      onPressed: () => showManualEntryFlow(context),
                      child: const Text('Add a game'),
                    ),
                  )
                : ListView.builder(
                    itemCount: games.length,
                    itemBuilder: (context, i) {
                      final game = games[i];
                      return GameResultTile(
                        game: game,
                        onTap: () => openGameDetail(context, game),
                        trailing: IconButton(
                          tooltip: 'Remove from ${list.name}',
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () => app.removeGameFromList(list.id, game.id),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _createList(BuildContext context) async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('New list'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'List name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(c, ctrl.text),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (name != null && name.trim().isNotEmpty && context.mounted) {
      await context.read<AppController>().createList(name);
    }
  }

  Future<void> _importBgg(BuildContext context) async {
    final app = context.read<AppController>();
    if (!app.hasToken || app.bggUsername.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add your BGG username and token to import a collection.')),
      );
      await showBggLoginDialog(context);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Importing your BGG collection…')),
    );
    final added = await app.importBggCollection();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(added < 0
            ? 'Import needs a BGG token and username.'
            : 'Imported $added new games.'),
      ),
    );
  }

  Future<void> _shareOwned(BuildContext context) async {
    final app = context.read<AppController>();
    final blob = jsonEncode({
      'games': app.owned.games.map((g) => g.toJson()).toList(),
      'exported_at': DateTime.now().toIso8601String(),
    });
    await Clipboard.setData(ClipboardData(text: blob));
    if (!context.mounted) return;
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Share Owned list'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            QrImageView(data: blob.length > 800 ? blob.substring(0, 800) : blob, size: 180),
            const SizedBox(height: 8),
            const Text('The full list is copied to the clipboard.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _mergeFriend(context);
            },
            child: const Text('Merge a friend list'),
          ),
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _mergeFriend(BuildContext context) async {
    final ctrl = TextEditingController();
    final blob = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Merge friend collection'),
        content: TextField(
          controller: ctrl,
          maxLines: 5,
          decoration: const InputDecoration(hintText: 'Paste share text'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, ctrl.text), child: const Text('Merge')),
        ],
      ),
    );
    ctrl.dispose();
    if (blob == null || blob.trim().isEmpty || !context.mounted) return;
    try {
      final added = await context.read<AppController>().mergeFriendCollection(blob);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Merged $added new games.')),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That share text could not be read.')),
      );
    }
  }
}
