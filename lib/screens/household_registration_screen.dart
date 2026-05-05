import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import 'add_members_screen.dart';
import '../services/api_service.dart';
import 'widgets/ui_components.dart';

class HouseholdRegistrationScreen extends StatefulWidget {
  /// When set, screen loads household and saves via PATCH (edit flow).
  final String? householdMongoId;

  const HouseholdRegistrationScreen({super.key, this.householdMongoId});

  @override
  State<HouseholdRegistrationScreen> createState() => _HouseholdRegistrationScreenState();
}

class _HouseholdRegistrationScreenState extends State<HouseholdRegistrationScreen> {
  final householdIdController = TextEditingController();
  final villageController = TextEditingController();
  final gpsController = TextEditingController();
  final familySizeController = TextEditingController();
  final waterSourceController = TextEditingController();
  final electricityController = TextEditingController();
  final housingTypeController = TextEditingController();
  bool _saving = false;
  bool _loading = false;

  bool get _isEdit => widget.householdMongoId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _loadHousehold();
    } else {
      _checkDraft();
    }
    _setupDraftListeners();
  }

  void _setupDraftListeners() {
    final controllers = [
      householdIdController,
      villageController,
      gpsController,
      familySizeController,
      waterSourceController,
      electricityController,
      housingTypeController,
    ];
    for (final controller in controllers) {
      controller.addListener(_saveDraft);
    }
  }

  Future<void> _checkDraft() async {
    setState(() => _loading = true);
    try {
      // For new records, we don't have an ID yet, but maybe we can check by a temporary ID or just use a default one
      // However, usually we generate a UUID for new records.
      final tempId = const Uuid().v4();
      householdIdController.text = tempId;
      
      // Check if there's any draft (in a real app, you might want to resume the last draft)
      // For now, let's just generate a new ID and if we find a draft with that ID (unlikely) we load it.
      // Better: let's see if there are ANY drafts and ask the user if they want to resume.
      // For simplicity in this phase, let's just support saving drafts for now.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    householdIdController.dispose();
    villageController.dispose();
    gpsController.dispose();
    familySizeController.dispose();
    waterSourceController.dispose();
    electricityController.dispose();
    housingTypeController.dispose();
    super.dispose();
  }

  Future<void> _loadHousehold() async {
    setState(() => _loading = true);
    try {
      final doc = await ApiService.instance.fetchHousehold(widget.householdMongoId!);
      if (!mounted) return;
      householdIdController.text = doc['householdId']?.toString() ?? '';
      villageController.text = doc['villageArea']?.toString() ?? '';
      gpsController.text = doc['gpsLocation']?.toString() ?? '';
      familySizeController.text = doc['familySize']?.toString() ?? '';
      waterSourceController.text = doc['waterSource']?.toString() ?? '';
      electricityController.text = doc['electricityAvailability']?.toString() ?? '';
      housingTypeController.text = doc['housingType']?.toString() ?? '';
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    try {
      final payload = _buildPayload();

      if (_isEdit) {
        await ApiService.instance.updateHousehold(widget.householdMongoId!, payload);
        // Clear draft if it was a draft
        await ApiService.instance.deleteDraft(widget.householdMongoId!);
        if (!mounted) return;
        Navigator.of(context).pop(true);
        return;
      }

      final created = await ApiService.instance.createHousehold(payload);
      // Clear draft if it was a draft
      await ApiService.instance.deleteDraft(householdIdController.text.trim());
      
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AddMembersScreen(householdMongoId: created['_id'].toString()),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Map<String, dynamic> _buildPayload() {
    return {
      'householdId': householdIdController.text.trim(),
      'villageArea': villageController.text.trim(),
      'gpsLocation': gpsController.text.trim(),
      'familySize': int.tryParse(familySizeController.text.trim()) ?? 1,
      'waterSource': waterSourceController.text.trim(),
      'electricityAvailability': electricityController.text.trim(),
      'housingType': housingTypeController.text.trim(),
    };
  }

  Future<void> _saveDraft() async {
    final id = _isEdit ? widget.householdMongoId! : householdIdController.text.trim();
    if (id.isEmpty) return;
    await ApiService.instance.saveDraft(id, _buildPayload());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        title: Text(_isEdit ? 'Edit Household' : 'Household Registration'),
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: const [Padding(padding: EdgeInsets.only(right: 14), child: Icon(Icons.wifi))],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 20),
              children: [
                const FieldLabel('Household ID *'),
                const SizedBox(height: 8),
                StyledTextField(
                  controller: householdIdController,
                  hintText: 'e.g., HH-2026-001',
                  readOnly: _isEdit,
                ),
                const SizedBox(height: 14),
                const FieldLabel('Village / Area Name *'),
                const SizedBox(height: 8),
                StyledTextField(controller: villageController, hintText: 'e.g., Bole, Addis Ababa'),
                const SizedBox(height: 14),
                const FieldLabel('GPS Location *'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: StyledTextField(
                        controller: gpsController,
                        hintText: 'Tap to capture location',
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 56,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () {},
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Icon(Icons.location_on_outlined, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const FieldLabel('Number of Family Members *'),
                const SizedBox(height: 8),
                StyledTextField(controller: familySizeController, hintText: 'e.g., 5'),
                const SizedBox(height: 14),
                const FieldLabel('Water Source *'),
                const SizedBox(height: 8),
                StyledTextField(controller: waterSourceController, hintText: 'e.g., Piped'),
                const SizedBox(height: 14),
                const FieldLabel('Electricity Availability *'),
                const SizedBox(height: 8),
                StyledTextField(controller: electricityController, hintText: 'e.g., Available'),
                const SizedBox(height: 14),
                const FieldLabel('Housing Type *'),
                const SizedBox(height: 8),
                StyledTextField(controller: housingTypeController, hintText: 'e.g., Apartment'),
                const SizedBox(height: 16),
                primaryButton(
                  _saving ? 'Saving...' : (_isEdit ? 'Save Changes' : 'Save & Add Members'),
                  onTap: _saving ? () {} : _submit,
                ),
                if (_isEdit) ...[
                  const SizedBox(height: 12),
                  outlineButton(
                    'Add members',
                    icon: Icons.person_add_alt_outlined,
                    onTap: _saving
                        ? () {}
                        : () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    AddMembersScreen(householdMongoId: widget.householdMongoId!),
                              ),
                            );
                          },
                  ),
                ],
              ],
            ),
    );
  }
}
