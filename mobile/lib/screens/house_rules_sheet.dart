import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/game.dart';
import '../state/app_controller.dart';

Future<void> showHouseRulesSheet(BuildContext context, Game game) async {
  final app = context.read<AppController>();
  final controller = TextEditingController(
    text: app.houseRulesFor(game.id) ?? game.houseRules ?? '',
  );
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('House rules · ${game.name}', style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text('Saved on this device for this game, including Game Night tools.'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 8,
              decoration: const InputDecoration(
                hintText: 'House rules, common mistakes, variants…',
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  await app.saveHouseRules(game.id, controller.text);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save notes'),
              ),
            ),
          ],
        ),
      );
    },
  );
  controller.dispose();
}
