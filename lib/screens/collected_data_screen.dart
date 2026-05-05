import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'household_registration_screen.dart';
import 'widgets/ui_components.dart';

class CollectedDataScreen extends StatefulWidget {
  const CollectedDataScreen({super.key});

  @override
  State<CollectedDataScreen> createState() => _CollectedDataScreenState();
}

class _CollectedDataScreenState extends State<CollectedDataScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _records = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await ApiService.instance.fetchHouseholds();
      final records = (data['records'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (!mounted) return;
      setState(() {
        _records = records;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _deleteRecord(String id) async {
    try {
      await ApiService.instance.deleteHousehold(id);
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalText = _loading ? '...' : _records.length.toString();
    return Scaffold(
      backgroundColor: kBg,
      appBar: topBar('Collected Data'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
        children: [
          Text('Total Records: $totalText', style: const TextStyle(color: Color(0xFF666666), fontSize: 15)),
          const SizedBox(height: 10),
          if (_loading) const Center(child: CircularProgressIndicator()),
          ..._records.map(
            (record) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DataCard(
                id: record['householdId']?.toString() ?? '-',
                area: record['villageArea']?.toString() ?? '-',
                members: '${record['membersCount'] ?? 0} members',
                synced: (record['status']?.toString() ?? 'pending') == 'synced',
                isDraft: record['isDraft'] == true,
                onEdit: () async {
                  final changed = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => HouseholdRegistrationScreen(
                        householdMongoId: record['id']?.toString(),
                      ),
                    ),
                  );
                  if (changed == true && mounted) await _load();
                },
                onDelete: () => _deleteRecord(record['id'].toString()),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
