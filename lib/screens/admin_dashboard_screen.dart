import 'package:flutter/material.dart';
import 'login_screen.dart';
import '../services/api_service.dart';
import 'widgets/ui_components.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  bool _loading = true;
  Map<String, dynamic>? _stats;
  Map<String, dynamic>? _monitoring;
  List<Map<String, dynamic>> _enumerators = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        ApiService.instance.fetchAdminStats(),
        ApiService.instance.fetchMonitoring(),
        ApiService.instance.fetchEnumerators(),
      ]);
      
      if (!mounted) return;
      setState(() {
        _stats = results[0] as Map<String, dynamic>;
        _monitoring = results[1] as Map<String, dynamic>;
        final enumData = results[2];
        if (enumData is List) {
          _enumerators = List<Map<String, dynamic>>.from(enumData);
        } else if (enumData is Map && enumData['data'] is List) {
          _enumerators = List<Map<String, dynamic>>.from(enumData['data']);
        }
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load admin data: $e')),
      );
    }
  }

  Future<void> _logout() async {
    // In a real app, clear session/token here
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        title: const Text('Admin Portal'),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: _logout,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  _headerSection(),
                  const SizedBox(height: 20),
                  _statsGrid(),
                  const SizedBox(height: 24),
                  _alertsSection(),
                  const SizedBox(height: 24),
                  const Text('Enumerator Performance', 
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  ..._enumerators.map((e) => _enumeratorCard(e)),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  Widget _headerSection() {
    final activeCount = _monitoring?['activeNow'] ?? 0;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('National Census', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            Text('Supervisor Overview', style: TextStyle(color: Colors.grey, fontSize: 16)),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              const Icon(Icons.sensors, color: Colors.green, size: 20),
              const SizedBox(width: 8),
              Text('$activeCount Active', style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statsGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [
        _miniStatCard('Enumerators', _stats?['totalEnumerators']?.toString() ?? '0', Icons.people, Colors.blue),
        _miniStatCard('Households', _stats?['totalHouseholds']?.toString() ?? '0', Icons.home, Colors.purple),
        _miniStatCard('Pending', _stats?['pendingSync']?.toString() ?? '0', Icons.sync_problem, Colors.orange),
        _miniStatCard('Synced', _stats?['syncedCount']?.toString() ?? '0', Icons.check_circle, Colors.green),
      ],
    );
  }

  Widget _miniStatCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _alertsSection() {
    final alerts = (_monitoring?['alerts'] as List? ?? []);
    if (alerts.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('System Alerts', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(12)),
              child: Text('${alerts.length}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...alerts.map((a) => Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFFEBEE),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.red.shade100),
          ),
          child: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.red),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Inactive: ${a['enumerator']}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFB71C1C))),
                    Text('${a['id']} has not synced in 24h', style: const TextStyle(fontSize: 13, color: Color(0xFFC62828))),
                  ],
                ),
              ),
            ],
          ),
        )),
      ],
    );
  }

  Future<void> _reassign(Map<String, dynamic> enumerator) async {
    final districtController = TextEditingController(text: enumerator['assignedDistrict']);
    final areaController = TextEditingController(text: enumerator['coverageArea'] ?? '');

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Reassign ${enumerator['fullName']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: districtController,
              decoration: const InputDecoration(labelText: 'Assigned District'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: areaController,
              decoration: const InputDecoration(labelText: 'Coverage Area'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Update'),
          ),
        ],
      ),
    );

    if (result == true) {
      try {
        await ApiService.instance.updateEnumeratorAssignment(
          userId: enumerator['id'],
          assignedDistrict: districtController.text.trim(),
          coverageArea: areaController.text.trim(),
        );
        _load();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update: $e')),
        );
      }
    }
  }

  Widget _enumeratorCard(Map<String, dynamic> e) {
    final rate = e['performance']?['rate'] ?? 0;
    final lastActiveStr = e['lastActive'] != null 
        ? DateTime.parse(e['lastActive']).toLocal().toString().split('.')[0] 
        : 'Never';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: kPrimary.withOpacity(0.1),
                child: Text(e['fullName']?[0] ?? '?', style: const TextStyle(color: kPrimary, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e['fullName'] ?? 'Unknown', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Text(e['assignedDistrict'] ?? 'No District', style: const TextStyle(color: Colors.grey, fontSize: 14)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('$rate%', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kPrimary)),
                  const Text('Complete', style: TextStyle(fontSize: 10, color: Colors.grey)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: rate / 100,
            backgroundColor: Colors.grey.shade100,
            color: kPrimary,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Last seen: $lastActiveStr', style: const TextStyle(fontSize: 12, color: Colors.grey)),
              TextButton.icon(
                onPressed: () => _reassign(e), 
                icon: const Icon(Icons.edit_location_outlined, size: 16),
                label: const Text('Reassign', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
