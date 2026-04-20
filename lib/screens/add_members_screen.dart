import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'widgets/ui_components.dart';

class AddMembersScreen extends StatefulWidget {
  final String householdMongoId;

  const AddMembersScreen({super.key, required this.householdMongoId});

  @override
  State<AddMembersScreen> createState() => _AddMembersScreenState();
}

class _AddMembersScreenState extends State<AddMembersScreen> {
  final fullNameController = TextEditingController();
  final ageController = TextEditingController();
  final genderController = TextEditingController();
  final educationController = TextEditingController();
  final employmentController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    fullNameController.dispose();
    ageController.dispose();
    genderController.dispose();
    educationController.dispose();
    employmentController.dispose();
    super.dispose();
  }

  Future<void> _addMember() async {
    setState(() => _saving = true);
    try {
      await ApiService.instance.addMember(
        householdMongoId: widget.householdMongoId,
        payload: {
          'fullName': fullNameController.text.trim(),
          'age': int.tryParse(ageController.text.trim()) ?? 0,
          'gender': genderController.text.trim(),
          'educationLevel': educationController.text.trim(),
          'employmentStatus': employmentController.text.trim(),
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Member added successfully')),
      );
      fullNameController.clear();
      ageController.clear();
      genderController.clear();
      educationController.clear();
      employmentController.clear();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        title: const Text('Add Family Members'),
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: const [Padding(padding: EdgeInsets.only(right: 14), child: Icon(Icons.wifi))],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 20, 14, 20),
        children: [
          const Text('Member 1', style: TextStyle(fontSize: 33, fontWeight: FontWeight.w600)),
          const SizedBox(height: 18),
          const FieldLabel('Full Name *'),
          const SizedBox(height: 8),
          StyledTextField(controller: fullNameController, hintText: 'e.g., Sara Tesfaye'),
          const SizedBox(height: 14),
          const FieldLabel('Age *'),
          const SizedBox(height: 8),
          StyledTextField(controller: ageController, hintText: 'e.g., 28'),
          const SizedBox(height: 14),
          const FieldLabel('Gender *'),
          const SizedBox(height: 8),
          StyledTextField(controller: genderController, hintText: 'e.g., Female'),
          const SizedBox(height: 14),
          const FieldLabel('Education Level *'),
          const SizedBox(height: 8),
          StyledTextField(controller: educationController, hintText: 'e.g., Secondary'),
          const SizedBox(height: 14),
          const FieldLabel('Employment Status *'),
          const SizedBox(height: 8),
          StyledTextField(controller: employmentController, hintText: 'e.g., Student'),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _addMember,
              icon: const Icon(Icons.person_add_alt_rounded),
              label: Text(_saving ? 'Adding...' : 'Add Member'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                backgroundColor: const Color(0xFFDCEAF8),
                foregroundColor: kPrimary,
                elevation: 0,
                textStyle: const TextStyle(fontSize: 26, fontWeight: FontWeight.w500),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
