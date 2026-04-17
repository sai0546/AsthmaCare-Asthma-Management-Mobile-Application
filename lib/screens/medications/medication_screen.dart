import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../utils/app_theme.dart';
import '../../utils/constants.dart';

class MedicationScreen extends StatefulWidget {
  const MedicationScreen({super.key});
  @override
  State<MedicationScreen> createState() => _MedicationScreenState();
}

class _MedicationScreenState extends State<MedicationScreen> {
  final Map<int, bool> _takenToday = {};

  @override
  void initState() {
    super.initState();
    _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    await Permission.notification.request();
  }

  void _deleteMedication(int id) {
    context.read<AppState>().removeMedication(id);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Medication removed'), backgroundColor: AppColors.secondaryText),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final meds = appState.medications;
    final adherence = meds.isEmpty ? 0 : ((_takenToday.values.where((v) => v).length / meds.length) * 100).round();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: AppColors.darkText), onPressed: () => context.pop()),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.calendar_today, size: 16, color: AppColors.primaryGreen),
            const SizedBox(width: 6),
            Text(DateFormat('MMM d').format(DateTime.now()), style: const TextStyle(fontSize: 14, color: AppColors.darkText)),
          ],
        ),
        centerTitle: true,
        actions: [IconButton(icon: const Icon(Icons.more_horiz, color: AppColors.darkText), onPressed: () {})],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Medication', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                    Text('Keep track of your health', style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('$adherence%', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800,
                        color: adherence >= 80 ? AppColors.primaryGreen : AppColors.emergencyRed)),
                    Row(children: [
                      Icon(Icons.trending_up, size: 14, color: AppColors.primaryGreen),
                      const SizedBox(width: 2),
                      Text('ADHERENCE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.secondaryText)),
                    ]),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: adherence / 100,
                minHeight: 6,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(adherence >= 80 ? AppColors.primaryGreen : AppColors.emergencyRed),
              ),
            ),
            const SizedBox(height: 24),
            // Today's Schedule
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Today's Schedule", style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                TextButton(onPressed: () {}, child: Text('See All', style: TextStyle(color: AppColors.primaryGreen, fontWeight: FontWeight.w600))),
              ],
            ),
            const SizedBox(height: 8),
            ...meds.asMap().entries.map((entry) {
              final i = entry.key;
              final med = entry.value;
              final log = appState.todayLogs.cast<MedicationLog?>().firstWhere((l) => l!.medicationId == med.id, orElse: () => null);
              final taken = log?.taken ?? false;
              final times = ['8:00 AM', '2:00 PM', '8:00 PM'];
              final time = times[i % 3];
              final status = taken ? 'DONE' : i == 0 ? 'UPCOMING' : '';

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: taken ? Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.3)) : null,
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => appState.markMedicationAsTaken(med.id!, !taken),
                      child: Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          color: taken ? AppColors.primaryGreen : Colors.transparent,
                          shape: BoxShape.circle,
                          border: Border.all(color: taken ? AppColors.primaryGreen : Colors.grey.shade300, width: 2),
                        ),
                        child: taken ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(time, style: TextStyle(color: taken ? AppColors.secondaryText : AppColors.emergencyRed, fontWeight: FontWeight.w600, fontSize: 13)),
                              if (status.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: taken ? AppColors.paleGreen : AppColors.lightRed,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(status, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
                                      color: taken ? AppColors.primaryGreen : AppColors.emergencyRed)),
                                ),
                              ],
                            ],
                          ),
                          Text(med.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                          Text('${med.dosage} • ${med.type}', style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                    Icon(Icons.medication, color: taken ? AppColors.primaryGreen : AppColors.secondaryText),
                  ],
                ),
              );
            }),
            const SizedBox(height: 16),
            // Add Medication
            SizedBox(
              width: double.infinity, height: 56,
              child: ElevatedButton.icon(
                onPressed: () => _showAddMedDialog(context),
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Add New Medication', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              ),
            ),
            const SizedBox(height: 24),
            // My Medications
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('My Medications', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                IconButton(icon: const Icon(Icons.tune, color: AppColors.secondaryText), onPressed: () {}),
              ],
            ),
            const SizedBox(height: 12),
            if (meds.isEmpty)
              Center(child: Text('No medications added yet', style: Theme.of(context).textTheme.bodyMedium))
            else
              GridView.builder(
                shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2, childAspectRatio: 0.85, crossAxisSpacing: 12, mainAxisSpacing: 12,
                ),
                itemCount: meds.length,
                itemBuilder: (ctx, i) {
                  final med = meds[i];
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: med.type == 'Rescue' ? AppColors.lightBlue : AppColors.paleGreen,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(med.type.toUpperCase(), style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700,
                                  color: med.type == 'Rescue' ? AppColors.primaryBlue : AppColors.primaryGreen)),
                            ),
                            GestureDetector(
                              onTap: () {
                                if (med.id != null) _deleteMedication(med.id!);
                              },
                              child: const Icon(Icons.delete_outline, size: 20, color: AppColors.emergencyRed),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(med.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                        Text(med.dosage, style: Theme.of(context).textTheme.bodySmall),
                        const Spacer(),
                        Text('${med.remainingPuffs}', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800,
                            color: med.remainingPuffs < 20 ? AppColors.emergencyRed : AppColors.primaryBlue)),
                        Text('puffs left', style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: med.remainingPuffs / 200,
                            minHeight: 4,
                            backgroundColor: Colors.grey.shade200,
                            valueColor: AlwaysStoppedAnimation(med.remainingPuffs < 20 ? AppColors.emergencyRed : AppColors.primaryBlue),
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (med.refillDate != null)
                          Row(children: [
                            Icon(Icons.refresh, size: 12, color: med.remainingPuffs < 20 ? AppColors.emergencyRed : AppColors.secondaryText),
                            const SizedBox(width: 4),
                            Text('Refill: ${med.refillDate}', style: TextStyle(fontSize: 10,
                                color: med.remainingPuffs < 20 ? AppColors.emergencyRed : AppColors.secondaryText)),
                          ]),
                      ],
                    ),
                  );
                },
              ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  void _showAddMedDialog(BuildContext context) {
    final nameC = TextEditingController();
    final dosageC = TextEditingController();
    String type = 'Rescue';
    String freq = 'Twice daily';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: StatefulBuilder(builder: (ctx, setSheetState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),
            Text('Add Medication', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            TextFormField(controller: nameC, decoration: const InputDecoration(hintText: 'Medication Name')),
            const SizedBox(height: 12),
            TextFormField(controller: dosageC, decoration: const InputDecoration(hintText: 'Dosage (e.g. 2 Puffs)')),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: type,
              decoration: const InputDecoration(hintText: 'Type'),
              items: AppConstants.medicationTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
              onChanged: (v) => setSheetState(() => type = v!),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: freq,
              decoration: const InputDecoration(hintText: 'Frequency'),
              items: AppConstants.frequencies.map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
              onChanged: (v) => setSheetState(() => freq = v!),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity, height: 52,
              child: ElevatedButton(
                onPressed: () {
                  if (nameC.text.isEmpty || dosageC.text.isEmpty) return;
                  final appState = context.read<AppState>();
                  appState.addMedication(Medication(
                    userId: appState.currentUser!.id!,
                    name: nameC.text, type: type, dosage: dosageC.text,
                    frequency: freq, remainingPuffs: 200,
                    refillDate: DateFormat('MMM d').format(DateTime.now().add(const Duration(days: 30))),
                  ));
                  Navigator.pop(ctx);
                },
                child: const Text('Add Medication'),
              ),
            ),
          ],
        )),
      ),
    );
  }
}
