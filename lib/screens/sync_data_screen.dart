import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'widgets/ui_components.dart';

class SyncDataScreen extends StatefulWidget {
  const SyncDataScreen({super.key});

  @override
  State<SyncDataScreen> createState() => _SyncDataScreenState();
}

class _SyncDataScreenState extends State<SyncDataScreen> {
  bool _loading = true;
  bool _syncing = false;
  String connectionStatus = '...';
  int pendingRecords = 0;
  int totalSynced = 0;
  String serverStatus = '...';
  String lastSync = '...';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await ApiService.instance.fetchSyncStatus();
      if (!mounted) return;
      setState(() {
        connectionStatus = data['connectionStatus']?.toString() ?? 'Unknown';
        pendingRecords = int.tryParse(data['pendingRecords'].toString()) ?? 0;
        totalSynced = int.tryParse(data['totalSynced'].toString()) ?? 0;
        serverStatus = data['serverStatus']?.toString() ?? 'Unknown';
        lastSync = data['lastSync']?.toString() ?? '-';
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _runSync() async {
    setState(() => _syncing = true);
    try {
      final results = await ApiService.instance.runSync();
      await _load();
      if (!mounted) return;
      
      final msg = 'Sync Complete: ${results['created'] ?? 0} created, ${results['updated'] ?? 0} updated';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.green),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString().replaceFirst('Exception: ', '')), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: topBar('Sync Data'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
        children: [
          metricCard(
            icon: Icons.wifi,
            iconBg: const Color(0xFFDCEBFA),
            iconColor: const Color(0xFF4CAF50),
            title: 'Connection Status',
            value: _loading ? '...' : connectionStatus,
          ),
          const SizedBox(height: 14),
          Container(
            decoration: cardDecoration(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleIcon(
                      icon: Icons.access_time_rounded,
                      bgColor: Color(0xFFFDEECF),
                      iconColor: Color(0xFFF59E0B),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Pending Records', style: TextStyle(color: Color(0xFF636363), fontSize: 18)),
                          Text('$pendingRecords', style: TextStyle(fontSize: 44, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Text(
                  'These records are stored locally and need to be\nsynced with the central server.',
                  style: TextStyle(color: Color(0xFF636363), fontSize: 18),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          primaryButton(
            _syncing ? 'Syncing...' : 'Sync with Server',
            icon: Icons.upload_outlined,
            onTap: _syncing ? () {} : _runSync,
          ),
          const SizedBox(height: 18),
          const Text('Sync Information', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Container(
            decoration: cardDecoration(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              children: [
                InfoRow(label: 'Last Sync:', value: lastSync),
                SizedBox(height: 10),
                InfoRow(label: 'Total Synced:', value: '$totalSynced records'),
                SizedBox(height: 10),
                InfoRow(label: 'Server Status:', value: serverStatus, valueColor: Color(0xFF4CAF50)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
