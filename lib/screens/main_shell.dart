import 'package:flutter/material.dart';

import 'collected_data_screen.dart';
import 'dashboard.dart';
import 'profile_screen.dart';
import 'sync_data_screen.dart';
import 'widgets/ui_components.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    const pages = [
      DashboardScreen(),
      CollectedDataScreen(),
      SyncDataScreen(),
      ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: kBg,
      body: pages[currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: (value) => setState(() => currentIndex = value),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: kPrimary,
        unselectedItemColor: Colors.grey.shade600,
        selectedLabelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.storage_outlined), label: 'Data'),
          BottomNavigationBarItem(icon: Icon(Icons.sync_alt_outlined), label: 'Sync'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}
