import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../utils/app_theme.dart';
import '../../services/notification_service.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});
  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  final List<String> _commonIssues = [
    'Shortness of breath', 'Frequent coughing', 'Chest tightness',
    'Wheezing during sleep', 'Exercise-induced asthma', 'Need medication refill',
    'Weather triggers', 'Allergic reaction', 'Peak flow decrease'
  ];

  final Set<String> _selectedIssues = {};

  void _deleteAppointment(int id) {
    context.read<AppState>().removeAppointment(id);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Appointment removed'), backgroundColor: AppColors.secondaryText),
    );
  }

  void _makeCall(String? phone) async {
    if (phone == null || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No contact number linked to this doctor.')));
      return;
    }
    final Uri launchUri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  void _showMessageDialog(String doctorName, String? phone) {
    if (phone == null || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No contact number linked to this doctor.')));
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text('Message Dr. $doctorName', style: const TextStyle(fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select your current symptoms:', style: TextStyle(fontSize: 13, color: Colors.grey)),
              const SizedBox(height: 16),
              SizedBox(
                height: 250,
                width: double.maxFinite,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _commonIssues.length,
                  itemBuilder: (ctx, i) {
                    final issue = _commonIssues[i];
                    final isSelected = _selectedIssues.contains(issue);
                    return CheckboxListTile(
                      value: isSelected,
                      title: Text(issue, style: const TextStyle(fontSize: 14)),
                      onChanged: (v) => setDialogState(() => v! ? _selectedIssues.add(issue) : _selectedIssues.remove(issue)),
                      activeColor: AppColors.primaryGreen,
                    );
                  },
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: _selectedIssues.isEmpty ? null : () async {
                final message = "URGENT (ASTHMA CARE): Hello Dr. $doctorName, I am facing severe asthma issues: ${_selectedIssues.join(', ')}. Please advise.";
                _selectedIssues.clear();
                Navigator.pop(ctx);
                
                final Uri smsUri = Uri(scheme: 'sms', path: phone, queryParameters: {'body': message});
                if (await canLaunchUrl(smsUri)) {
                  await launchUrl(smsUri);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not open SMS app.')));
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryGreen, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Text('Send SMS'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final now = DateTime.now();
    
    final upcoming = appState.appointments.where((a) {
      try {
        final d = DateFormat('yyyy-MM-dd').parse(a.date);
        return d.isAfter(now.subtract(const Duration(days: 1)));
      } catch (_) { return false; }
    }).toList();

    final past = appState.appointments.where((a) {
      try {
        final d = DateFormat('yyyy-MM-dd').parse(a.date);
        return d.isBefore(now.subtract(const Duration(days: 1)));
      } catch (_) { return true; }
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.darkText, size: 20), onPressed: () => GoRouter.of(context).go('/home')),
        title: const Text('Care Team', style: TextStyle(color: AppColors.darkText, fontWeight: FontWeight.w900)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            const Text('Next Visit', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            if (upcoming.isEmpty)
              _EmptyState(onAdd: () => _showAddDialog(context))
            else
              _AptCard(appointment: upcoming.first, onDelete: () => _deleteAppointment(upcoming.first.id!)),
            
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity, height: 56,
              child: ElevatedButton.icon(
                onPressed: () => _showAddDialog(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('SCHEDULE APPOINTMENT', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1)),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryGreen, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              ),
            ),
            
            if (past.isNotEmpty) ...[
              const SizedBox(height: 48),
              const Text('Completed Schedules', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 16),
              ...past.map((a) => _PastHistoryItem(appointment: a)),
            ],

            const SizedBox(height: 48),
            const Text('My Specialists', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            if (upcoming.isEmpty && past.isEmpty)
              const Center(child: Text('No active specialists. Add an appointment first.', style: TextStyle(color: Colors.grey, fontSize: 13)))
            else
              ..._getUniqueDoctors(appState.appointments).map((doc) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _SpecialistCard(
                  name: doc['name']!,
                  specialty: doc['specialty']!,
                  phone: doc['phone'],
                  onCall: () => _makeCall(doc['phone']),
                  onMessage: () => _showMessageDialog(doc['name']!, doc['phone']),
                ),
              )),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  List<Map<String, String?>> _getUniqueDoctors(List<Appointment> apts) {
    final seen = <String>{};
    final doctors = <Map<String, String?>>[];
    for (var a in apts) {
      if (!seen.contains(a.doctorName)) {
        seen.add(a.doctorName);
        doctors.add({'name': a.doctorName, 'specialty': a.specialty ?? 'Pulmonologist', 'phone': a.doctorPhone});
      }
    }
    return doctors;
  }

  void _showAddDialog(BuildContext context) async {
    final nameC = TextEditingController();
    final specialtyC = TextEditingController();
    final phoneC = TextEditingController();
    DateTime? pickedDate;
    TimeOfDay? pickedTime;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(28, 24, 28, MediaQuery.of(ctx).viewInsets.bottom + 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('New Clinical Visit', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
              const SizedBox(height: 32),
              _InputLabel('Doctor Details'),
              Row(
                children: [
                  Expanded(child: TextField(controller: nameC, decoration: const InputDecoration(hintText: 'Doctor Name', prefixIcon: Icon(Icons.person)))),
                  const SizedBox(width: 8),
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () async {
                      if (await FlutterContacts.permissions.request(PermissionType.read) == PermissionStatus.granted) {
                        final contactId = await FlutterContacts.native.showPicker();
                        if (contactId != null) {
                          final fullContact = await FlutterContacts.get(contactId, properties: ContactProperties.allProperties);
                          if (fullContact != null) {
                            setModalState(() {
                              nameC.text = fullContact.displayName ?? '';
                              if (fullContact.phones.isNotEmpty) {
                                phoneC.text = fullContact.phones.first.number ?? '';
                              }
                            });
                          }
                        }
                      }
                    },
                    icon: const Icon(Icons.contact_phone, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(controller: phoneC, decoration: const InputDecoration(hintText: 'Phone Number', prefixIcon: Icon(Icons.phone)), keyboardType: TextInputType.phone),
              const SizedBox(height: 12),
              TextField(controller: specialtyC, decoration: const InputDecoration(hintText: 'Specialization (e.g. Pulmonologist)', prefixIcon: Icon(Icons.medical_services_outlined))),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _InputLabel('Select Date'),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final d = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)));
                        if (d != null) setModalState(() => pickedDate = d);
                      },
                      icon: const Icon(Icons.calendar_month, size: 18),
                      label: Text(pickedDate == null ? 'Select Date' : DateFormat('dd MMM, yyyy').format(pickedDate!)),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    ),
                  ])),
                  const SizedBox(width: 16),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _InputLabel('Select Time'),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final t = await showTimePicker(context: context, initialTime: TimeOfDay.now());
                        if (t != null) setModalState(() => pickedTime = t);
                      },
                      icon: const Icon(Icons.access_time_filled, size: 18),
                      label: Text(pickedTime == null ? 'Select Time' : pickedTime!.format(context)),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    ),
                  ])),
                ],
              ),
              const SizedBox(height: 48),
              SizedBox(
                width: double.infinity, height: 60,
                child: ElevatedButton(
                  onPressed: (nameC.text.isEmpty || pickedDate == null || pickedTime == null) ? null : () async {
                    final appState = context.read<AppState>();
                    final scheduledDateTime = DateTime(pickedDate!.year, pickedDate!.month, pickedDate!.day, pickedTime!.hour, pickedTime!.minute);
                    
                    final apt = Appointment(
                      userId: appState.currentUser!.id!,
                      doctorName: nameC.text,
                      doctorPhone: phoneC.text,
                      date: DateFormat('yyyy-MM-dd').format(pickedDate!),
                      time: pickedTime!.format(context),
                      specialty: specialtyC.text.isEmpty ? 'Pulmonologist' : specialtyC.text,
                    );
                    
                    await appState.addAppointment(apt);
                    
                    // Schedule Reminders (30, 15, 10 min)
                    await NotificationService.instance.scheduleAppointmentReminders(
                      id: 8000 + (pickedDate!.day + pickedTime!.hour), 
                      doctorName: nameC.text,
                      scheduledDateTime: scheduledDateTime,
                    );

                    if (mounted) Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.darkText, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  child: const Text('CONFIRM SCHEDULE', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InputLabel extends StatelessWidget {
  final String label;
  const _InputLabel(this.label);
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 8, left: 4), child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: AppColors.secondaryText)));
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyState({required this.onAdd});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.grey.shade100)),
      child: Column(children: [
        Icon(Icons.calendar_month_outlined, size: 64, color: AppColors.primaryGreen.withOpacity(0.2)),
        const SizedBox(height: 20),
        const Text('Establish Visit Plan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        const Text('Clinical appointments and therapy sessions will appear here.', style: TextStyle(color: Colors.grey, fontSize: 13), textAlign: TextAlign.center),
      ]),
    );
  }
}

class _AptCard extends StatelessWidget {
  final Appointment appointment;
  final VoidCallback onDelete;
  const _AptCard({required this.appointment, required this.onDelete});
  @override
  Widget build(BuildContext context) {
    final date = DateFormat('yyyy-MM-dd').parse(appointment.date);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 24, offset: const Offset(0, 8))]),
      child: Column(children: [
        Row(children: [
          Container(width: 60, height: 60, decoration: BoxDecoration(color: AppColors.primaryGreen.withOpacity(0.1), shape: BoxShape.circle), child: Center(child: Text('${DateFormat('MMM\ndd').format(date).toUpperCase()}', textAlign: TextAlign.center, style: const TextStyle(color: AppColors.primaryGreen, fontWeight: FontWeight.w900, fontSize: 13, height: 1.1)))),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [const Icon(Icons.access_time_filled, size: 14, color: AppColors.primaryGreen), const SizedBox(width: 4), Text(appointment.time, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12))]),
            const SizedBox(height: 4),
            Text('Dr. ${appointment.doctorName}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
            Text(appointment.specialty ?? 'Asthma Review', style: TextStyle(color: Colors.grey.shade500, fontSize: 13, fontWeight: FontWeight.w500)),
          ])),
        ]),
        const SizedBox(height: 24),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: onDelete, style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)), padding: const EdgeInsets.symmetric(vertical: 14)), child: const Text('Cancel Visit', style: TextStyle(color: AppColors.emergencyRed, fontWeight: FontWeight.w800)))),
          const SizedBox(width: 12),
          Expanded(child: ElevatedButton(onPressed: () {}, style: ElevatedButton.styleFrom(backgroundColor: AppColors.darkText, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)), padding: const EdgeInsets.symmetric(vertical: 14), elevation: 0), child: const Text('Session Details', style: TextStyle(fontWeight: FontWeight.w900)))),
        ]),
      ]),
    );
  }
}

class _PastHistoryItem extends StatelessWidget {
  final Appointment appointment;
  const _PastHistoryItem({required this.appointment});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade100)),
      child: Row(children: [
        CircleAvatar(backgroundColor: AppColors.primaryBlue.withOpacity(0.05), radius: 24, child: const Icon(Icons.check_circle, color: AppColors.primaryBlue, size: 24)),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(appointment.specialty ?? 'Clinical Review', style: const TextStyle(fontWeight: FontWeight.w900)),
          Text('${appointment.date} • Dr. ${appointment.doctorName}', style: const TextStyle(color: AppColors.tertiaryText, fontSize: 12, fontWeight: FontWeight.w600)),
        ])),
      ]),
    );
  }
}

class _SpecialistCard extends StatelessWidget {
  final String name, specialty;
  final String? phone;
  final VoidCallback onCall, onMessage;
  const _SpecialistCard({required this.name, required this.specialty, this.phone, required this.onCall, required this.onMessage});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.darkText, AppColors.darkText.withOpacity(0.85)]), borderRadius: BorderRadius.circular(32)),
      child: Column(children: [
        Row(children: [
          CircleAvatar(radius: 32, backgroundColor: Colors.white24, child: const Icon(Icons.person, color: Colors.white, size: 40)),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
            Text(specialty, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
            if (phone != null && phone!.isNotEmpty) Text(phone!, style: const TextStyle(color: AppColors.primaryGreen, fontSize: 12, fontWeight: FontWeight.w800)),
          ])),
        ]),
        const SizedBox(height: 24),
        Row(children: [
          Expanded(child: ElevatedButton.icon(onPressed: onCall, icon: const Icon(Icons.phone_in_talk_rounded, size: 18), label: const Text('CALL CLINIC'), style: ElevatedButton.styleFrom(backgroundColor: Colors.white.withOpacity(0.12), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)), padding: const EdgeInsets.symmetric(vertical: 14)))),
          const SizedBox(width: 12),
          Expanded(child: ElevatedButton.icon(onPressed: onMessage, icon: const Icon(Icons.message_rounded, size: 18), label: const Text('MESSAGE'), style: ElevatedButton.styleFrom(backgroundColor: Colors.white.withOpacity(0.12), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)), padding: const EdgeInsets.symmetric(vertical: 14)))),
        ]),
      ]),
    );
  }
}
