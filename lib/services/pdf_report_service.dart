import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';

class PdfReportService {
  static Future<void> generateAndDownloadReport({
    required User user,
    required List<Symptom> symptoms,
    required List<PeakFlow> peakFlows,
    required List<Medication> medications,
    required List<FoodLog> foodLogs,
    required List<VoiceAssessment>? voiceAssessments,
    required List<EmergencyEvent> emergencyHistory,
    required List<Appointment> appointments,
    required List<EmergencyContact> emergencyContacts,
  }) async {
    final pdf = pw.Document();
    final now = DateTime.now();
    final dateFormat = DateFormat('dd MMM yyyy');
    final dateTimeFormat = DateFormat('dd MMM yyyy, hh:mm a');

    // Professional color palette
    final primaryColor = PdfColor.fromHex('#2E7D32');
    final darkColor = PdfColor.fromHex('#1A1A2E');
    final accentBlue = PdfColor.fromHex('#1565C0');

    // Styles
    final sectionTitle = pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: darkColor);
    final normalStyle = const pw.TextStyle(fontSize: 10);
    final boldStyle = pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold);
    final smallGrey = const pw.TextStyle(fontSize: 8, color: PdfColors.grey600);

    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      header: (context) => _buildHeader(user, now, dateFormat, primaryColor),
      footer: (context) => _buildFooter(context),
      build: (context) => [
        // Report Title
        pw.Center(child: pw.Text('ASTHMA HEALTH REPORT',
          style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: primaryColor, letterSpacing: 1.5))),
        pw.SizedBox(height: 4),
        pw.Center(child: pw.Text('Report Date: ${dateTimeFormat.format(now)}', style: smallGrey)),
        pw.SizedBox(height: 4),
        pw.Center(child: pw.Text('Reporting Period: Last ${symptoms.length > 0 ? symptoms.length : 0} recorded entries', style: smallGrey)),
        pw.Divider(color: primaryColor, thickness: 2),
        pw.SizedBox(height: 16),

        // Section 1: Patient Information
        _sectionHeader('1. PATIENT INFORMATION', sectionTitle),
        pw.SizedBox(height: 8),
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey300),
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Column(children: [
            _infoRow('Full Name', user.name, boldStyle, normalStyle),
            _infoRow('Email', user.email, boldStyle, normalStyle),
            _infoRow('Age', '${user.age} years', boldStyle, normalStyle),
            _infoRow('Year of Diagnosis', user.diagnosisYear?.toString() ?? 'Not specified', boldStyle, normalStyle),
            _infoRow('Personal Best Peak Flow', '${user.personalBestPeakFlow} L/min', boldStyle, normalStyle),
          ]),
        ),
        pw.SizedBox(height: 20),

        // Section 2: Emergency Contacts
        _sectionHeader('2. EMERGENCY CONTACTS', sectionTitle),
        pw.SizedBox(height: 8),
        if (emergencyContacts.isEmpty)
          pw.Text('No emergency contacts configured.', style: normalStyle)
        else
          _buildTable(
            headers: ['Name', 'Relationship', 'Phone', 'Priority'],
            rows: emergencyContacts.map((c) => [
              c.name, c.relationship, c.phone, c.isPrimary ? 'Primary' : 'Secondary',
            ]).toList(),
          ),
        pw.SizedBox(height: 20),

        // Section 3: Current Medications
        _sectionHeader('3. CURRENT MEDICATIONS', sectionTitle),
        pw.SizedBox(height: 8),
        if (medications.isEmpty)
          pw.Text('No medications recorded.', style: normalStyle)
        else
          _buildTable(
            headers: ['Medication', 'Type', 'Dosage', 'Frequency', 'Remaining Puffs'],
            rows: medications.map((m) => [
              m.name, m.type, m.dosage, m.frequency, '${m.remainingPuffs}',
            ]).toList(),
          ),
        pw.SizedBox(height: 20),

        // Section 4: Symptom Summary
        _sectionHeader('4. SYMPTOM TRACKING SUMMARY', sectionTitle),
        pw.SizedBox(height: 8),
        pw.Text('Total symptom entries recorded: ${symptoms.length}', style: normalStyle),
        pw.SizedBox(height: 8),
        if (symptoms.isNotEmpty) ...[
          _buildTable(
            headers: ['Symptom Type', 'Days Reported', 'Frequency (%)'],
            rows: [
              ['Cough', '${symptoms.where((s) => s.cough).length}', '${_pct(symptoms.where((s) => s.cough).length, symptoms.length)}%'],
              ['Wheezing', '${symptoms.where((s) => s.wheezing).length}', '${_pct(symptoms.where((s) => s.wheezing).length, symptoms.length)}%'],
              ['Shortness of Breath', '${symptoms.where((s) => s.shortnessBreath).length}', '${_pct(symptoms.where((s) => s.shortnessBreath).length, symptoms.length)}%'],
              ['Chest Tightness', '${symptoms.where((s) => s.chestTightness).length}', '${_pct(symptoms.where((s) => s.chestTightness).length, symptoms.length)}%'],
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Text('Trigger Analysis:', style: boldStyle),
          pw.SizedBox(height: 4),
          _buildTable(
            headers: ['Trigger', 'Occurrences', 'Frequency (%)'],
            rows: [
              ['Exercise', '${symptoms.where((s) => s.triggerExercise).length}', '${_pct(symptoms.where((s) => s.triggerExercise).length, symptoms.length)}%'],
              ['Cold Air', '${symptoms.where((s) => s.triggerCold).length}', '${_pct(symptoms.where((s) => s.triggerCold).length, symptoms.length)}%'],
              ['Pollen', '${symptoms.where((s) => s.triggerPollen).length}', '${_pct(symptoms.where((s) => s.triggerPollen).length, symptoms.length)}%'],
              ['Dust', '${symptoms.where((s) => s.triggerDust).length}', '${_pct(symptoms.where((s) => s.triggerDust).length, symptoms.length)}%'],
              ['Smoke', '${symptoms.where((s) => s.triggerSmoke).length}', '${_pct(symptoms.where((s) => s.triggerSmoke).length, symptoms.length)}%'],
              ['Stress', '${symptoms.where((s) => s.triggerStress).length}', '${_pct(symptoms.where((s) => s.triggerStress).length, symptoms.length)}%'],
              ['Food', '${symptoms.where((s) => s.triggerFood).length}', '${_pct(symptoms.where((s) => s.triggerFood).length, symptoms.length)}%'],
            ],
          ),
        ],
        pw.SizedBox(height: 20),

        // Section 5: Peak Flow Readings
        _sectionHeader('5. PEAK FLOW READINGS', sectionTitle),
        pw.SizedBox(height: 8),
        if (peakFlows.isEmpty)
          pw.Text('No peak flow readings recorded.', style: normalStyle)
        else ...[
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceAround, children: [
              _statBlock('Average', '${(peakFlows.map((p) => p.reading).reduce((a, b) => a + b) / peakFlows.length).round()} L/min', accentBlue),
              _statBlock('Highest', '${peakFlows.map((p) => p.reading).reduce((a, b) => a > b ? a : b)} L/min', primaryColor),
              _statBlock('Lowest', '${peakFlows.map((p) => p.reading).reduce((a, b) => a < b ? a : b)} L/min', PdfColor.fromHex('#EF4444')),
              _statBlock('Total Readings', '${peakFlows.length}', darkColor),
            ]),
          ),
          pw.SizedBox(height: 8),
          _buildTable(
            headers: ['Date', 'Reading (L/min)', 'Zone', 'Notes'],
            rows: peakFlows.take(20).map((p) => [
              _formatDate(p.date), '${p.reading}', p.zone, p.notes ?? '-',
            ]).toList(),
          ),
        ],
        pw.SizedBox(height: 20),

        // Section 6: Voice Assessments
        if (voiceAssessments != null && voiceAssessments.isNotEmpty) ...[
          _sectionHeader('6. VOICE BREATHING ASSESSMENTS', sectionTitle),
          pw.SizedBox(height: 8),
          _buildTable(
            headers: ['Date', 'Breathing Rate (bpm)', 'Severity Score', 'Status'],
            rows: voiceAssessments.take(10).map((v) => [
              _formatDate(v.date), '${v.breathingRate}', '${v.severityScore}/10', v.status,
            ]).toList(),
          ),
          pw.SizedBox(height: 20),
        ],

        // Section 7: Appointments
        _sectionHeader('${voiceAssessments != null && voiceAssessments.isNotEmpty ? "7" : "6"}. UPCOMING APPOINTMENTS', sectionTitle),
        pw.SizedBox(height: 8),
        if (appointments.isEmpty)
          pw.Text('No appointments scheduled.', style: normalStyle)
        else
          _buildTable(
            headers: ['Doctor', 'Date', 'Time', 'Specialty'],
            rows: appointments.map((a) => [
              a.doctorName, a.date, a.time, a.specialty ?? '-',
            ]).toList(),
          ),
        pw.SizedBox(height: 20),

        // Section 8: Emergency History
        _sectionHeader('${voiceAssessments != null && voiceAssessments.isNotEmpty ? "8" : "7"}. EMERGENCY ALERT HISTORY', sectionTitle),
        pw.SizedBox(height: 8),
        if (emergencyHistory.isEmpty)
          pw.Text('No emergency events recorded. This is a positive indicator.', style: normalStyle)
        else
          _buildTable(
            headers: ['Date', 'Trigger', 'Severity', 'Action Taken'],
            rows: emergencyHistory.take(10).map((e) => [
              _formatDate(e.date), e.triggerType, '${e.severity}/10', e.actionTaken,
            ]).toList(),
          ),
        pw.SizedBox(height: 24),

        // Disclaimer
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey400),
            borderRadius: pw.BorderRadius.circular(6),
            color: PdfColors.grey50,
          ),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('MEDICAL DISCLAIMER', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.red700)),
            pw.SizedBox(height: 4),
            pw.Text(
              'This report is generated by the AsthmaCare application for personal health tracking purposes only. '
              'It does NOT constitute a medical diagnosis, prescription, or professional medical advice. '
              'Always consult a qualified healthcare provider for medical guidance, diagnosis, or treatment. '
              'The data contained in this report is self-reported by the user and may not be complete or clinically accurate. '
              'Do not use this report as a substitute for professional medical care.',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
            ),
          ]),
        ),
      ],
    ));

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: 'AsthmaCare_Report_${dateFormat.format(now).replaceAll(' ', '_')}',
    );
  }

  static Future<void> generateAndShareReport({
    required User user,
    required List<Symptom> symptoms,
    required List<PeakFlow> peakFlows,
    required List<Medication> medications,
    required List<FoodLog> foodLogs,
    required List<VoiceAssessment>? voiceAssessments,
    required List<EmergencyEvent> emergencyHistory,
    required List<Appointment> appointments,
    required List<EmergencyContact> emergencyContacts,
  }) async {
    final pdf = pw.Document();
    final now = DateTime.now();
    final dateFormat = DateFormat('dd MMM yyyy');
    // ... SAME BUILD LOGIC ...
    // To keep it clean, I'll refactor the common logic into a private method or just reuse layoutPdf logic
    // Actually, Printing.sharePdf is best
    
    // I will refactor later if needed, for now just implement the share call
    final bytes = await _generatePdfBytes(
        user: user, symptoms: symptoms, peakFlows: peakFlows,
        medications: medications, foodLogs: foodLogs,
        voiceAssessments: voiceAssessments, emergencyHistory: emergencyHistory,
        appointments: appointments, emergencyContacts: emergencyContacts
    );

    await Printing.sharePdf(
      bytes: bytes,
      filename: 'AsthmaCare_Report_${dateFormat.format(now).replaceAll(' ', '_')}.pdf',
    );
  }

  static Future<Uint8List> _generatePdfBytes({
    required User user,
    required List<Symptom> symptoms,
    required List<PeakFlow> peakFlows,
    required List<Medication> medications,
    required List<FoodLog> foodLogs,
    required List<VoiceAssessment>? voiceAssessments,
    required List<EmergencyEvent> emergencyHistory,
    required List<Appointment> appointments,
    required List<EmergencyContact> emergencyContacts,
  }) async {
    final pdf = pw.Document();
    final now = DateTime.now();
    final dateFormat = DateFormat('dd MMM yyyy');
    final dateTimeFormat = DateFormat('dd MMM yyyy, hh:mm a');
    final primaryColor = PdfColor.fromHex('#2E7D32');
    final darkColor = PdfColor.fromHex('#1A1A2E');
    final accentBlue = PdfColor.fromHex('#1565C0');
    final sectionTitle = pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: darkColor);
    final normalStyle = const pw.TextStyle(fontSize: 10);
    final boldStyle = pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold);
    final smallGrey = const pw.TextStyle(fontSize: 8, color: PdfColors.grey600);

    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      header: (context) => _buildHeader(user, now, dateFormat, primaryColor),
      footer: (context) => _buildFooter(context),
      build: (context) => [
        pw.Center(child: pw.Text('ASTHMA HEALTH REPORT', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: primaryColor, letterSpacing: 1.5))),
        pw.SizedBox(height: 4),
        pw.Center(child: pw.Text('Report Date: ${dateTimeFormat.format(now)}', style: smallGrey)),
        pw.Divider(color: primaryColor, thickness: 2),
        pw.SizedBox(height: 16),
        _sectionHeader('1. PATIENT INFORMATION', sectionTitle),
        pw.SizedBox(height: 8),
        _buildPatientCard(user, boldStyle, normalStyle),
        pw.SizedBox(height: 20),
        _sectionHeader('2. EMERGENCY CONTACTS', sectionTitle),
        _buildContactsTable(emergencyContacts, normalStyle),
        pw.SizedBox(height: 20),
        _sectionHeader('3. CURRENT MEDICATIONS', sectionTitle),
        _buildMedsTable(medications, normalStyle),
        pw.SizedBox(height: 20),
        _sectionHeader('4. SYMPTOM SUMMARY', sectionTitle),
        _buildSymptomSummary(symptoms, normalStyle, boldStyle),
        pw.SizedBox(height: 20),
        _sectionHeader('5. PEAK FLOW READINGS', sectionTitle),
        _buildPeakFlowSummary(peakFlows, accentBlue, primaryColor, darkColor, normalStyle),
        pw.SizedBox(height: 20),
        if (voiceAssessments != null && voiceAssessments.isNotEmpty) ...[
          _sectionHeader('6. VOICE ASSESSMENTS', sectionTitle),
          _buildVoiceTable(voiceAssessments),
          pw.SizedBox(height: 20),
        ],
        _sectionHeader('UPCOMING APPOINTMENTS', sectionTitle),
        _buildAppointmentsTable(appointments, normalStyle),
        pw.SizedBox(height: 20),
        _sectionHeader('EMERGENCY HISTORY', sectionTitle),
        _buildEmergencyTable(emergencyHistory, normalStyle),
        pw.SizedBox(height: 24),
        _buildDisclaimer(),
      ],
    ));
    return pdf.save();
  }

  static pw.Widget _buildPatientCard(User user, pw.TextStyle bold, pw.TextStyle normal) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey300), borderRadius: pw.BorderRadius.circular(6)),
      child: pw.Column(children: [
        _infoRow('Full Name', user.name, bold, normal),
        _infoRow('Email', user.email, bold, normal),
        _infoRow('Age', '${user.age} years', bold, normal),
        _infoRow('Diagnosis Year', user.diagnosisYear?.toString() ?? 'N/A', bold, normal),
        _infoRow('Best Peak Flow', '${user.personalBestPeakFlow} L/min', bold, normal),
      ]),
    );
  }

  static pw.Widget _buildContactsTable(List<EmergencyContact> contacts, pw.TextStyle style) {
     if (contacts.isEmpty) return pw.Text('No contacts configured.', style: style);
     return _buildTable(headers: ['Name', 'Relation', 'Phone'], rows: contacts.map((c) => [c.name, c.relationship, c.phone]).toList());
  }

  static pw.Widget _buildMedsTable(List<Medication> meds, pw.TextStyle style) {
    if (meds.isEmpty) return pw.Text('No medications.', style: style);
    return _buildTable(headers: ['Med', 'Type', 'Dose', 'Freq'], rows: meds.map((m) => [m.name, m.type, m.dosage, m.frequency]).toList());
  }

  static pw.Widget _buildSymptomSummary(List<Symptom> syms, pw.TextStyle normal, pw.TextStyle bold) {
     return pw.Column(children: [
        pw.Text('Total recorded: ${syms.length}', style: normal),
        _buildTable(headers: ['Type', 'Count', '%'], rows: [
          ['Cough', '${syms.where((s) => s.cough).length}', '${_pct(syms.where((s) => s.cough).length, syms.length)}%'],
          ['Wheezing', '${syms.where((s) => s.wheezing).length}', '${_pct(syms.where((s) => s.wheezing).length, syms.length)}%'],
        ]),
     ]);
  }

  static pw.Widget _buildPeakFlowSummary(List<PeakFlow> pfs, PdfColor b, PdfColor g, PdfColor d, pw.TextStyle n) {
    if (pfs.isEmpty) return pw.Text('No peak flow data.', style: n);
    return pw.Column(children: [
      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceAround, children: [
        _statBlock('Average', '${(pfs.map((p) => p.reading).reduce((a, b) => a + b) / pfs.length).round()} L/min', b),
        _statBlock('Max', '${pfs.map((p) => p.reading).reduce((a, b) => a > b ? a : b)} L/min', g),
      ]),
      _buildTable(headers: ['Date', 'Value', 'Zone'], rows: pfs.take(10).map((p) => [_formatDate(p.date), '${p.reading}', p.zone]).toList()),
    ]);
  }

  static pw.Widget _buildVoiceTable(List<VoiceAssessment> vas) {
    return _buildTable(headers: ['Date', 'BPM', 'Score'], rows: vas.take(10).map((v) => [_formatDate(v.date), '${v.breathingRate}', '${v.severityScore}/10']).toList());
  }

  static pw.Widget _buildAppointmentsTable(List<Appointment> apts, pw.TextStyle s) {
    if (apts.isEmpty) return pw.Text('No appointments.', style: s);
    return _buildTable(headers: ['Doctor', 'Date', 'Time'], rows: apts.map((a) => [a.doctorName, a.date, a.time]).toList());
  }

  static pw.Widget _buildEmergencyTable(List<EmergencyEvent> evs, pw.TextStyle s) {
    if (evs.isEmpty) return pw.Text('No emergency events.', style: s);
    return _buildTable(headers: ['Date', 'Trigger', 'Action'], rows: evs.take(5).map((e) => [_formatDate(e.date), e.triggerType, e.actionTaken]).toList());
  }

  static pw.Widget _buildDisclaimer() {
    return pw.Container(padding: const pw.EdgeInsets.all(10), color: PdfColors.grey50, child: pw.Text('MEDICAL DISCLAIMER: For tracking only. Consult a doctor.', style: const pw.TextStyle(fontSize: 8)));
  }

  static pw.Widget _buildHeader(User user, DateTime now, DateFormat fmt, PdfColor color) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 12),
      padding: const pw.EdgeInsets.only(bottom: 8),
      decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300))),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('AsthmaCare', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: color)),
            pw.Text('Health Management Report', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
          ]),
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
            pw.Text('Patient: ${user.name}', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
            pw.Text('Date: ${fmt.format(now)}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
          ]),
        ],
      ),
    );
  }

  static pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 12),
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300))),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('Confidential - For Patient Use Only', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey500)),
          pw.Text('Page ${context.pageNumber} of ${context.pagesCount}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
        ],
      ),
    );
  }

  static pw.Widget _sectionHeader(String title, pw.TextStyle style) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 10),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Text(title, style: style),
    );
  }

  static pw.Widget _infoRow(String label, String value, pw.TextStyle bold, pw.TextStyle normal) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(children: [
        pw.SizedBox(width: 180, child: pw.Text('$label:', style: bold)),
        pw.Expanded(child: pw.Text(value, style: normal)),
      ]),
    );
  }

  static pw.Widget _buildTable({required List<String> headers, required List<List<String>> rows}) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: headers.map((h) => pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(h, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
          )).toList(),
        ),
        ...rows.map((row) => pw.TableRow(
          children: row.map((cell) => pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(cell, style: const pw.TextStyle(fontSize: 9)),
          )).toList(),
        )),
      ],
    );
  }

  static pw.Widget _statBlock(String label, String value, PdfColor color) {
    return pw.Column(children: [
      pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
      pw.SizedBox(height: 2),
      pw.Text(value, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: color)),
    ]);
  }

  static int _pct(int count, int total) => total > 0 ? (count / total * 100).round() : 0;

  static String _formatDate(String isoDate) {
    try {
      return DateFormat('dd MMM yyyy').format(DateTime.parse(isoDate));
    } catch (_) {
      return isoDate;
    }
  }
}
