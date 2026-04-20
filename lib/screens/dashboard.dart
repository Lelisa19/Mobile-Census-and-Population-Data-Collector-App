import 'package:flutter/material.dart';

import 'collected_data_screen.dart';
import 'household_registration_screen.dart';
import 'sync_data_screen.dart';
import '../services/api_service.dart';
import 'widgets/ui_components.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loading = true;
  String _name = '...';
  String _role = '';
  String _totalHouseholds = '0';
  String _pendingSync = '0';
  String _assignedArea = '-';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final stats = await ApiService.instance.fetchDashboardStats();
      final user = ApiService.instance.loggedInUser;
      if (!mounted) return;
      setState(() {
        _name = (user?['fullName'] ?? 'User').toString();
        _role = (user?['role'] ?? '').toString();
        _totalHouseholds = (stats['totalHouseholds'] ?? 0).toString();
        _pendingSync = (stats['pendingSync'] ?? 0).toString();
        _assignedArea = (stats['assignedArea'] ?? '-').toString();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: kBg,
        appBar: topBar('Dashboard'),
        body: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            _welcomeCard(_name, _role),
            const SizedBox(height: 16),
            metricCard(
              icon: Icons.home_outlined,
              iconBg: const Color(0xFFE2F3E4),
              iconColor: const Color(0xFF4CAF50),
              title: 'Total Households',
              value: _loading ? '...' : _totalHouseholds,
            ),
            const SizedBox(height: 14),
            metricCard(
              icon: Icons.access_time_rounded,
              iconBg: const Color(0xFFFDEECF),
              iconColor: const Color(0xFFF59E0B),
              title: 'Pending Sync',
              value: _loading ? '...' : _pendingSync,
            ),
            const SizedBox(height: 14),
            metricCard(
              icon: Icons.location_on_outlined,
              iconBg: const Color(0xFFDAEAFC),
              iconColor: kPrimary,
              title: 'Assigned Area',
              value: _loading ? '...' : _assignedArea,
            ),
            const SizedBox(height: 16),
            primaryButton('Start New Survey', icon: Icons.add, onTap: () async {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HouseholdRegistrationScreen()),
              );
            }),
            const SizedBox(height: 10),
            secondaryFilledButton('View Collected Data', icon: Icons.list_alt, onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CollectedDataScreen()),
              );
            }),
            const SizedBox(height: 10),
            outlineButton('Sync Data', icon: Icons.upload_rounded, onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SyncDataScreen()),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _welcomeCard(String name, String role) {
    return Container(
      decoration: cardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Welcome back,', style: TextStyle(color: Color(0xFF6B6B6B), fontSize: 16)),
          const SizedBox(height: 6),
          Text(name, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(role, style: const TextStyle(color: kPrimary, fontSize: 24)),
        ],
      ),
    );
  }
}
