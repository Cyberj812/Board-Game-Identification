import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/game.dart';
import '../models/scan_record.dart';
import '../services/search_ranker.dart';
import '../state/app_controller.dart';
import '../widgets/common.dart';
import 'home_shell.dart';
import 'manual_entry.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _picker = ImagePicker();
  bool _busy = false;
  String? _status;

  Future<void> _chooseSource() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('Take a photo'),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from gallery'),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source != null) await _scan(source);
  }

  Future<void> _scan(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 88,
    );
    if (picked == null) return;
    if (!mounted) return;

    setState(() {
      _busy = true;
      _status = 'Reading the box…';
    });

    final app = context.read<AppController>();
    try {
      final file = File(picked.path);
      final ocr = await app.ocr.extract(file);
      final color = await app.ocr.extractDominantColorInt(file);
      final query = ocr.bestTitle.isNotEmpty ? ocr.bestTitle : ocr.fullText;

      if (query.trim().isEmpty) {
        setState(() => _status = 'No text found. Try brighter light or a closer photo.');
        return;
      }

      setState(() => _status = 'Matching “$query” on BoardGameGeek…');
      final local = app.instantLocalSearch(query);
      final remote = await app.bgg.searchGames(query, limit: 12);
      var candidates = SearchRanker.rank(query, [...local, ...remote.games], limit: 12);

      if (candidates.isNotEmpty) {
        final details = await app.bgg.getGameDetailsBatch(
          candidates.take(8).map((g) => g.id).toList(),
        );
        if (details.isNotEmpty) {
          final byId = {for (final g in details) g.id: g};
          candidates = SearchRanker.rank(
            query,
            candidates.map((g) => byId[g.id] == null ? g : g.mergeDetails(byId[g.id]!)).toList(),
            limit: 12,
          );
        }
      }

      if (!mounted) return;
      final chosen = await showModalBottomSheet<Game>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => _ConfirmScanSheet(
          imagePath: picked.path,
          ocrText: ocr.fullText,
          suggestedTitle: query,
          titleCandidates: ocr.titleCandidates.map((c) => c.text).toList(),
          matches: candidates,
          offlineMessage: remote.ok ? null : remote.message,
        ),
      );

      if (chosen != null) {
        chosen.boxColor ??= color;
        await app.cacheGame(chosen);
        await app.addHistory(ScanRecord(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          timestamp: DateTime.now(),
          ocrText: ocr.fullText,
          chosenTitle: chosen.name,
          game: chosen,
          imagePath: picked.path,
        ));
        if (mounted) openGameDetail(context, chosen);
      } else {
        await app.addHistory(ScanRecord(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          timestamp: DateTime.now(),
          ocrText: ocr.fullText,
          chosenTitle: query,
          imagePath: picked.path,
        ));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Scan failed. Try another photo.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _status = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PrimaryActionButton(
            icon: Icons.photo_camera,
            label: _busy ? 'Scanning…' : 'Scan a game box',
            onPressed: _busy ? null : _chooseSource,
          ),
          const SizedBox(height: 10),
          PrimaryActionButton(
            icon: Icons.edit,
            label: 'Add a game without a photo',
            filled: false,
            onPressed: () => showManualEntryFlow(context),
          ),
          if (_status != null) ...[
            const SizedBox(height: 12),
            StatusBanner(message: _status!, icon: Icons.document_scanner_outlined),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Text('Scan history', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              if (app.history.isNotEmpty)
                TextButton(
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Clear history?'),
                        content: const Text('This removes saved scans from this device.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Clear')),
                        ],
                      ),
                    );
                    if (ok == true) await app.clearHistory();
                  },
                  child: const Text('Clear'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: app.history.isEmpty
                ? const EmptyState(
                    icon: Icons.history,
                    title: 'No scans yet',
                    message: 'Photograph a box or pick a gallery image. You can confirm or correct the title before opening the game.',
                  )
                : ListView.builder(
                    itemCount: app.history.length,
                    itemBuilder: (context, i) {
                      final record = app.history[i];
                      final when = DateFormat.MMMd().add_jm().format(record.timestamp.toLocal());
                      return Card(
                        child: ListTile(
                          leading: record.imagePath != null && File(record.imagePath!).existsSync()
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.file(
                                    File(record.imagePath!),
                                    width: 56,
                                    height: 56,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : const Icon(Icons.history, size: 32),
                          title: Text(record.game?.name ?? record.chosenTitle ?? 'Unconfirmed scan'),
                          subtitle: Text('$when · ${record.ocrText.split('\n').first}'),
                          onTap: record.game == null
                              ? null
                              : () => openGameDetail(context, record.game!),
                          trailing: IconButton(
                            tooltip: 'Delete scan',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => app.deleteHistory(record.id),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmScanSheet extends StatefulWidget {
  const _ConfirmScanSheet({
    required this.imagePath,
    required this.ocrText,
    required this.suggestedTitle,
    required this.titleCandidates,
    required this.matches,
    this.offlineMessage,
  });

  final String imagePath;
  final String ocrText;
  final String suggestedTitle;
  final List<String> titleCandidates;
  final List<Game> matches;
  final String? offlineMessage;

  @override
  State<_ConfirmScanSheet> createState() => _ConfirmScanSheetState();
}

class _ConfirmScanSheetState extends State<_ConfirmScanSheet> {
  late final TextEditingController _title;
  late List<Game> _matches;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.suggestedTitle);
    _matches = widget.matches;
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _research() async {
    final app = context.read<AppController>();
    setState(() => _searching = true);
    final query = _title.text.trim();
    final local = app.instantLocalSearch(query);
    final remote = await app.bgg.searchGames(query, limit: 12);
    if (!mounted) return;
    setState(() {
      _matches = SearchRanker.rank(query, [...local, ...remote.games], limit: 12);
      _searching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.86,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scroll) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: ListView(
            controller: scroll,
            children: [
              Text('Confirm the game', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              if (widget.offlineMessage != null)
                StatusBanner(icon: Icons.cloud_off, message: widget.offlineMessage!),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(File(widget.imagePath), height: 140, fit: BoxFit.cover),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _title,
                decoration: const InputDecoration(
                  labelText: 'Detected title — edit if needed',
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in widget.titleCandidates.take(4))
                    ActionChip(
                      label: Text(c),
                      onPressed: () {
                        _title.text = c;
                        _research();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
              PrimaryActionButton(
                icon: Icons.search,
                label: _searching ? 'Searching…' : 'Search this title',
                filled: false,
                onPressed: _searching ? null : _research,
              ),
              const SizedBox(height: 12),
              if (_matches.isEmpty)
                const Text('No matches yet. Edit the title and search again, or add it manually.')
              else
                ..._matches.map(
                  (g) => GameResultTile(
                    game: g,
                    onTap: () => Navigator.pop(context, g),
                  ),
                ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  showManualEntryFlow(context, initialName: _title.text);
                },
                child: const Text('None of these — add manually'),
              ),
            ],
          ),
        );
      },
    );
  }
}
