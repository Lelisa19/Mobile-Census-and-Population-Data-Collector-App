import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'widgets/ui_components.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _loading = true;
  Map<String, dynamic> _user = {};
  Map<String, dynamic> _performance = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await ApiService.instance.fetchProfile();
      if (!mounted) return;
      setState(() {
        _user = Map<String, dynamic>.from(data['user'] as Map? ?? {});
        _performance = Map<String, dynamic>.from(data['performance'] as Map? ?? {});
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fullName = (_user['fullName'] ?? '...').toString();
    final role = (_user['role'] ?? '').toString();
    final employeeId = (_user['employeeId'] ?? '-').toString();
    final email = (_user['email'] ?? '-').toString();
    final phone = (_user['phone'] ?? '-').toString();
    final district = (_user['assignedDistrict'] ?? '-').toString();
    final coverage = (_user['coverageArea'] ?? '-').toString();
    final householdsCollected = (_performance['householdsCollected'] ?? 0).toString();
    final completionRate = (_performance['completionRate'] ?? 0).toString();

    return Scaffold(
      backgroundColor: kBg,
      appBar: topBar('Profile'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
        children: [
          Container(
            decoration: cardDecoration(),
            padding: const EdgeInsets.fromLTRB(14, 20, 14, 22),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 44,
                  backgroundColor: kPrimary,
                  child: Icon(Icons.person_outline_rounded, color: Colors.white, size: 48),
                ),
                const SizedBox(height: 12),
                Text(fullName, style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(role, style: const TextStyle(color: kPrimary, fontSize: 22)),
                const SizedBox(height: 10),
                Text('Employee ID: $employeeId', style: const TextStyle(color: Color(0xFF666666), fontSize: 18)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('Contact Information', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Container(
            decoration: cardDecoration(),
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
            child: Column(
              children: [
                IconInfoRow(icon: Icons.email_outlined, title: 'Email', value: email),
                const SizedBox(height: 14),
                IconInfoRow(icon: Icons.phone_outlined, title: 'Phone', value: phone),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('Assignment Details', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Container(
            decoration: cardDecoration(),
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconInfoRow(
                  icon: Icons.location_on_outlined,
                  title: 'Assigned District',
                  value: district,
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(left: 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Coverage Area', style: TextStyle(color: Color(0xFF666666), fontSize: 14)),
                      const SizedBox(height: 4),
                      Text(coverage, style: const TextStyle(fontSize: 18)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('Performance Summary', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Container(
            decoration: cardDecoration(),
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _loading ? 'Loading...' : 'Households Collected: $householdsCollected',
                  style: const TextStyle(fontSize: 18),
                ),
                const SizedBox(height: 8),
                Text(
                  _loading ? '' : 'Completion Rate: $completionRate%',
                  style: const TextStyle(fontSize: 18),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
