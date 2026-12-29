import 'dart:math';

import 'package:flutter/material.dart';

class DiceScreen extends StatefulWidget {
  const DiceScreen({super.key});

  @override
  State<DiceScreen> createState() => _DiceScreenState();
}

class _DiceScreenState extends State<DiceScreen> {
  static const _types = ['d4', 'd6', 'd8', 'd10', 'd12', 'd20', 'd100'];
  String _type = 'd6';
  int _count = 2;
  List<int> _rolls = [];

  void _roll() {
    final sides = int.parse(_type.substring(1));
    setState(() {
      _rolls = List.generate(_count, (_) => Random().nextInt(sides) + 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = _rolls.fold<int>(0, (a, b) => a + b);
    return Scaffold(
      appBar: AppBar(title: const Text('Dice roller')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Die type'),
              items: [
                for (final t in _types) DropdownMenuItem(value: t, child: Text(t)),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _type = v);
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text('Dice'),
                Expanded(
                  child: Slider(
                    value: _count.toDouble(),
                    min: 1,
                    max: 10,
                    divisions: 9,
                    label: '$_count',
                    onChanged: (v) => setState(() => _count = v.round()),
                  ),
                ),
                Text('$_count'),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _roll,
                icon: const Icon(Icons.casino),
                label: const Text('Roll'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              ),
            ),
            const SizedBox(height: 24),
            if (_rolls.isNotEmpty) ...[
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final r in _rolls)
                    Container(
                      width: 72,
                      height: 72,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Theme.of(context).colorScheme.outline),
                      ),
                      child: Text('$r', style: Theme.of(context).textTheme.headlineMedium),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Total: $total', style: Theme.of(context).textTheme.headlineSmall),
            ],
          ],
        ),
      ),
    );
  }
}
