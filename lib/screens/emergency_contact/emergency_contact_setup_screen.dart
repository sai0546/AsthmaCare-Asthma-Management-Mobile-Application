import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../utils/app_theme.dart';
import '../../utils/constants.dart';
import '../../services/emergency_call_service.dart';

class EmergencyContactSetupScreen extends StatefulWidget {
  const EmergencyContactSetupScreen({super.key});

  @override
  State<EmergencyContactSetupScreen> createState() => _EmergencyContactSetupScreenState();
}

class _EmergencyContactSetupScreenState extends State<EmergencyContactSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  String _relationship = 'Spouse';
  bool _isPrimary = true;
  bool _autoAlert = true;
  bool _contactAdded = false;
  bool _permissionGranted = false;
  final List<EmergencyContact> _addedContacts = [];

  @override
  void initState() {
    super.initState();
    _checkPermissionStatus();
  }

  Future<void> _checkPermissionStatus() async {
    final granted = await EmergencyCallService.instance.hasCallPermission();
    if (mounted) {
      setState(() => _permissionGranted = granted);
    }
  }

  Future<void> _requestPhonePermission() async {
    final result = await EmergencyCallService.instance.requestCallPermission();
    setState(() => _permissionGranted = result);
    if (!result && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Phone call permission is required for emergency auto-dialing!'),
          backgroundColor: AppColors.emergencyRed,
        ),
      );
    }
  }

  Future<void> _addContact() async {
    if (!_formKey.currentState!.validate()) return;
    
    // Check permission first
    if (!_permissionGranted) {
      await _requestPhonePermission();
      if (!_permissionGranted) return;
    }

    final appState = context.read<AppState>();
    final contact = EmergencyContact(
      userId: appState.currentUser!.id!,
      name: _nameController.text.trim(),
      relationship: _relationship,
      phone: _phoneController.text.trim(),
      isPrimary: _isPrimary,
      autoAlert: _autoAlert,
    );
    await appState.addEmergencyContact(contact);
    setState(() {
      _addedContacts.add(contact);
      _contactAdded = true;
      _nameController.clear();
      _phoneController.clear();
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Emergency contact added!'),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                Text(
                  '⚠️ IMPORTANT - SETUP EMERGENCY SOS',
                  style: TextStyle(
                    color: AppColors.warningYellow,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
                // Warning Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.lightRed,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.emergencyRed.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.warning_amber_rounded, size: 40, color: AppColors.emergencyRed),
                      const SizedBox(height: 12),
                      Text(
                        '🚨 MANDATORY STEP',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800, color: AppColors.emergencyRed,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'You must add an emergency contact and allow call permissions to use this application.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.darkText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Text('ADD EMERGENCY CONTACT', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 20),
                // Contact Name
                Text('Contact Name *', style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(hintText: 'Sarah Smith'),
                  validator: (v) => v == null || v.isEmpty ? 'Name is required' : null,
                ),
                const SizedBox(height: 16),
                // Relationship
                Text('Relationship *', style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _relationship,
                  decoration: const InputDecoration(),
                  items: AppConstants.relationships
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (v) => setState(() => _relationship = v!),
                ),
                const SizedBox(height: 16),
                // Phone
                Text('Phone Number *', style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(hintText: '(555) 123-4567'),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Phone is required';
                    if (v.length < 7) return 'Enter a valid phone number';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                // Toggles
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Set as Primary Contact'),
                  value: _isPrimary,
                  activeColor: AppColors.primaryGreen,
                  onChanged: (v) => setState(() => _isPrimary = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Auto-alert on severe symptoms'),
                  value: _autoAlert,
                  activeColor: AppColors.primaryGreen,
                  onChanged: (v) => setState(() => _autoAlert = v),
                ),
                const SizedBox(height: 16),

                // **PERMISSION SECTION**
                if (!_permissionGranted)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.paleGreen,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primaryGreen.withOpacity(0.5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.phone_in_talk, color: AppColors.primaryGreen),
                            const SizedBox(width: 8),
                            Expanded(child: Text('Phone Permission Required', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryGreen))),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text('To enable the automatic SOS dialing feature, the app needs permission to make phone calls directly.', style: TextStyle(fontSize: 13)),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _requestPhonePermission,
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryGreen),
                            child: const Text('GRANT PERMISSION'),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Add contact button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: _permissionGranted ? _addContact : () {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please grant phone permissions first.')));
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('ADD CONTACT'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryGreen,
                      side: const BorderSide(color: AppColors.primaryGreen),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Added contacts
                if (_addedContacts.isNotEmpty) ...[
                  Text('Added Contacts:', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  ..._addedContacts.map((c) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.paleGreen,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle, color: AppColors.primaryGreen),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                              Text('${c.relationship} • ${c.phone}', style: Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )),
                ],
                const SizedBox(height: 24),
                // Save & Continue
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: (_contactAdded && _permissionGranted) ? () => GoRouter.of(context).go('/home') : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: (_contactAdded && _permissionGranted) ? AppColors.primaryGreen : Colors.grey.shade300,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.save),
                        SizedBox(width: 8),
                        Text('SAVE & CONTINUE', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (!_contactAdded || !_permissionGranted)
                  Center(
                    child: Text(
                      '⚠️ You cannot skip this step',
                      style: TextStyle(color: AppColors.emergencyRed, fontWeight: FontWeight.w500, fontSize: 13),
                    ),
                  ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

