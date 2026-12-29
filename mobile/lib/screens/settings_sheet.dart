import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state/app_controller.dart';

Future<void> showSettingsSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _SettingsSheet(),
  );
}

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Settings', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Text('Appearance', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final mode in ['system', 'light', 'dark'])
                  ChoiceChip(
                    label: Text(mode[0].toUpperCase() + mode.substring(1)),
                    selected: app.themeModeName == mode,
                    onSelected: (_) => app.setThemeMode(mode),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.account_circle_outlined),
              title: const Text('BoardGameGeek login'),
              subtitle: Text(
                app.hasToken
                    ? 'Token saved${app.bggUsername.isEmpty ? '' : ' for ${app.bggUsername}'}'
                    : 'Optional. Search works without a token; collection import needs one.',
              ),
              onTap: () {
                Navigator.pop(context);
                showBggLoginDialog(context);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.bug_report_outlined),
              title: const Text('Report a bug'),
              onTap: () => launchUrl(
                Uri.parse('https://github.com/Cyberj812/Board-Game-Identification/issues/new?template=bug_report.md'),
                mode: LaunchMode.externalApplication,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Board Game Snap 1.1.0',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showBggLoginDialog(BuildContext context) async {
  final app = context.read<AppController>();
  final userCtrl = TextEditingController(text: app.bggUsername);
  final tokenCtrl = TextEditingController(text: app.bggToken ?? '');
  await showDialog(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('BGG account'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'A personal BGG API token is optional for search and game details. It is required to import your collection. The token stays on this device.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: userCtrl,
              decoration: const InputDecoration(labelText: 'BGG username'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: tokenCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'API token'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            await app.saveCredentials(userCtrl.text, tokenCtrl.text);
            if (c.mounted) Navigator.pop(c);
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
  userCtrl.dispose();
  tokenCtrl.dispose();
}
