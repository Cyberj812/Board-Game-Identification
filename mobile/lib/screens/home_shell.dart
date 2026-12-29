import 'package:flutter/material.dart';

import '../models/game.dart';
import 'discover_screen.dart';
import 'game_detail_screen.dart';
import 'game_night_screen.dart';
import 'library_screen.dart';
import 'scan_screen.dart';
import 'settings_sheet.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _titles = ['Scan', 'Library', 'Discover', 'Game Night'];

  @override
  Widget build(BuildContext context) {
    const pages = [
      ScanScreen(),
      LibraryScreen(),
      DiscoverScreen(),
      GameNightScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => showSettingsSheet(context),
          ),
        ],
      ),
      body: SafeArea(child: pages[_index]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.photo_camera_outlined),
            selectedIcon: Icon(Icons.photo_camera),
            label: 'Scan',
          ),
          NavigationDestination(
            icon: Icon(Icons.library_books_outlined),
            selectedIcon: Icon(Icons.library_books),
            label: 'Library',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
            selectedIcon: Icon(Icons.search),
            label: 'Discover',
          ),
          NavigationDestination(
            icon: Icon(Icons.nightlife_outlined),
            selectedIcon: Icon(Icons.nightlife),
            label: 'Game Night',
          ),
        ],
      ),
    );
  }
}

void openGameDetail(BuildContext context, Game game) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => GameDetailLoader(game: game),
    ),
  );
}
