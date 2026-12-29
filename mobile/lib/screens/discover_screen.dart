import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/game.dart';
import '../services/bgg_service.dart';
import '../services/search_ranker.dart';
import '../state/app_controller.dart';
import '../widgets/common.dart';
import 'home_shell.dart';
import 'manual_entry.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _queryCtrl = TextEditingController();
  Timer? _debounce;
  int _generation = 0;

  String _query = '';
  List<Game> _local = [];
  List<Game> _remote = [];
  bool _searching = false;
  bool _hydrating = false;
  String? _status;
  BggFailureKind _failure = BggFailureKind.none;

  int? _minPlayers;
  int? _maxPlayers;
  double? _maxWeight;

  @override
  void dispose() {
    _debounce?.cancel();
    _queryCtrl.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    setState(() => _query = value);
    _debounce?.cancel();
    final app = context.read<AppController>();
    final trimmed = value.trim();
    if (trimmed.length < 2) {
      setState(() {
        _local = [];
        _remote = [];
        _searching = false;
        _status = null;
        _failure = BggFailureKind.none;
      });
      return;
    }

    setState(() {
      _local = app.instantLocalSearch(trimmed);
      _searching = true;
      _status = 'Searching saved games and BoardGameGeek…';
    });

    _debounce = Timer(const Duration(milliseconds: 280), () {
      _runRemoteSearch(trimmed);
    });
  }

  Future<void> _runRemoteSearch(String query) async {
    final gen = ++_generation;
    final app = context.read<AppController>();
    final result = await app.bgg.searchGames(query, limit: 30);
    if (!mounted || gen != _generation) return;

    setState(() {
      _remote = result.games;
      _searching = false;
      _failure = result.failure;
      if (result.ok) {
        _status = result.games.isEmpty
            ? 'No BGG matches. Try a shorter title or check spelling.'
            : null;
      } else {
        _status = result.message ?? 'Live search is unavailable. Showing saved matches.';
      }
    });

    if (result.games.isEmpty) return;
    setState(() => _hydrating = true);
    final details = await app.bgg.getGameDetailsBatch(
      result.games.take(12).map((g) => g.id).toList(),
    );
    if (!mounted || gen != _generation) return;
    if (details.isNotEmpty) {
      final byId = {for (final g in details) g.id: g};
      final merged = result.games.map((g) {
        final d = byId[g.id];
        if (d == null) return g;
        app.cacheGame(d);
        return g.mergeDetails(d);
      }).toList();
      setState(() {
        _remote = SearchRanker.rank(query, merged, limit: 30);
        _hydrating = false;
      });
    } else {
      setState(() => _hydrating = false);
    }
  }

  List<Game> get _combined {
    final seen = <String>{};
    final out = <Game>[];
    for (final g in [..._local, ..._remote]) {
      if (seen.add(g.id)) out.add(g);
    }
    return out.where(_matchesFilters).toList();
  }

  bool _matchesFilters(Game g) {
    if (_minPlayers != null && g.maxPlayers > 0 && g.maxPlayers < _minPlayers!) {
      return false;
    }
    if (_maxPlayers != null && g.minPlayers > 0 && g.minPlayers > _maxPlayers!) {
      return false;
    }
    if (_maxWeight != null && g.weight != null && g.weight! > _maxWeight!) {
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final showingSearch = _query.trim().length >= 2;
    final results = _combined;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        children: [
          TextField(
            controller: _queryCtrl,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search games by title',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _queryCtrl.clear();
                        _onQueryChanged('');
                      },
                      icon: const Icon(Icons.clear),
                    ),
            ),
            onChanged: _onQueryChanged,
            onSubmitted: (v) {
              _debounce?.cancel();
              if (v.trim().length >= 2) _runRemoteSearch(v.trim());
            },
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilterChip(
                      label: const Text('2–4 players'),
                      selected: _minPlayers == 2 && _maxPlayers == 4,
                      onSelected: (sel) => setState(() {
                        _minPlayers = sel ? 2 : null;
                        _maxPlayers = sel ? 4 : null;
                      }),
                    ),
                    FilterChip(
                      label: const Text('Lighter games'),
                      selected: _maxWeight == 2.5,
                      onSelected: (sel) => setState(() => _maxWeight = sel ? 2.5 : null),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Add a game manually',
                onPressed: () => showManualEntryFlow(context),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          if (_status != null)
            StatusBanner(
              icon: _failure == BggFailureKind.none ? Icons.search : Icons.cloud_off,
              message: _status!,
            ),
          if (_searching || _hydrating)
            const LinearProgressIndicator(minHeight: 3),
          const SizedBox(height: 8),
          Expanded(
            child: showingSearch
                ? _buildResults(results)
                : _buildPopular(app),
          ),
        ],
      ),
    );
  }

  Widget _buildResults(List<Game> results) {
    if (results.isEmpty && !_searching) {
      return EmptyState(
        icon: Icons.search_off,
        title: 'No matches yet',
        message: _status ?? 'Try the full title, or add the game manually.',
        action: FilledButton(
          onPressed: () => showManualEntryFlow(context, initialName: _query),
          child: const Text('Add manually'),
        ),
      );
    }
    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, i) {
        final game = results[i];
        final local = _local.any((g) => g.id == game.id);
        return GameResultTile(
          game: game,
          badge: local ? 'Saved' : null,
          onTap: () => openGameDetail(context, game),
        );
      },
    );
  }

  Widget _buildPopular(AppController app) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (app.popularOffline || app.popularFromCache)
          const StatusBanner(
            icon: Icons.cloud_off,
            message: 'Showing cached or bundled popular games. Pull to refresh when online.',
          ),
        Row(
          children: [
            Text('Popular now', style: Theme.of(context).textTheme.titleMedium),
            const Spacer(),
            TextButton(
              onPressed: app.refreshPopular,
              child: const Text('Refresh'),
            ),
          ],
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: app.refreshPopular,
            child: ListView.builder(
              itemCount: app.popular.length,
              itemBuilder: (context, i) {
                final game = app.popular[i];
                return GameResultTile(
                  game: game,
                  onTap: () => openGameDetail(context, game),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
