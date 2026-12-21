// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/arise_theme.dart';
import 'dashboard_screen.dart';
import 'elena_screen.dart';
import 'lessons_screen.dart';
import 'srs_review_screen.dart';
import 'vault_settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  static const List<String> _titles = [
    'ARISE • THE SYSTEM DE',
    'SHADOWING STUDIO',
    'SRS QUEST QUEUE',
    'ELENA • AI COACH',
    'VAULT & SYNC',
  ];

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DashboardScreen(
        onNavigateTab: (idx) => setState(() => _selectedIndex = idx),
      ),
      const LessonsScreen(),
      const SrsReviewScreen(),
      const ElenaScreen(),
      const VaultSettingsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AriseTheme.neonCyan,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(_titles[_selectedIndex]),
          ],
        ),
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.shield_outlined),
            selectedIcon: Icon(Icons.shield),
            label: 'System',
          ),
          NavigationDestination(
            icon: Icon(Icons.record_voice_over_outlined),
            selectedIcon: Icon(Icons.record_voice_over),
            label: 'Shadow',
          ),
          NavigationDestination(
            icon: Icon(Icons.style_outlined),
            selectedIcon: Icon(Icons.style),
            label: 'SRS',
          ),
          NavigationDestination(
            icon: Icon(Icons.psychology_outlined),
            selectedIcon: Icon(Icons.psychology),
            label: 'Elena',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Vault',
          ),
        ],
      ),
    );
  }
}
