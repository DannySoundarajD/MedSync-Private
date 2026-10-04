import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// used in date formatting below
import '../services/pdf_service.dart';
import '../providers/auth_provider.dart';
import '../services/audit_service.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';

class DoctorReviewScreen extends StatefulWidget {
  final String appointmentId;
  final Map<String, dynamic> appointmentData;

  const DoctorReviewScreen({
    super.key,
    required this.appointmentId,
    required this.appointmentData,
  });

  @override
  State<DoctorReviewScreen> createState() => _DoctorReviewScreenState();
}

class _DoctorReviewScreenState extends State<DoctorReviewScreen> {
  late TextEditingController _opinionController;
  late ScrollController _scrollController;
  bool _isSubmitting = false;

  // ── Shared Clinical Palette ──────────────────────────────────────
  static const Color _primaryBlue = Color(0xFF1565C0);
  static const Color _accentBlue = Color(0xFF1976D2);
  static const Color _deepSurface = Color(0xFFF0F6FF);
  static const Color _cardSurface = Color(0xFFFFFFFF);
  static const Color _textPrimary = Color(0xFF0D2137);
  static const Color _textMuted = Color(0xFF3D5A73);
  static const Color _successGreen = Color(0xFF2E7D32);
  static const Color _warningAmber = Color(0xFFE65100);
  static const Color _emergencyRed = Color(0xFFC62828);
  static const Color _dividerColor = Color(0xFFBBD6F5);

  @override
  void initState() {
    super.initState();
    _opinionController = TextEditingController(
      text: widget.appointmentData['doctor_opinion'] ?? '',
    );
    _scrollController = ScrollController();

    // HIPAA §164.312(b): Audit log when Doctor views patient PHI/appointment
    AuditService.log(
      action: 'viewed_record',
      resource: 'appointments',
      resourceId: widget.appointmentId,
      patientId: widget.appointmentData['patientId'],
    );
  }

  Future<void> _updateStatus(String status) async {
    setState(() => _isSubmitting = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.currentUser;

    try {
      await FirebaseFirestore.instance
          .collection('appointments')
          .doc(widget.appointmentId)
          .update({
            'status': status,
            'doctor_opinion': _opinionController.text.trim(),
            'reviewedAt': FieldValue.serverTimestamp(),
            // Assign the currently reviewing doctor if it was unassigned (e.g. SOS/Voice)
            'doctorId': user?.uid ?? widget.appointmentData['doctorId'],
            'doctorName': user?.name ?? widget.appointmentData['doctorName'],
          });

      // HIPAA §164.312(b): Audit log when Doctor modifies PHI
      AuditService.log(
        action: 'updated',
        resource: 'appointments',
        resourceId: widget.appointmentId,
        patientId: widget.appointmentData['patientId'],
        extra: {'status_changed_to': status},
      );

      if (status == 'confirmed') {
        final patientId = widget.appointmentData['patientId'];
        if (patientId != null) {
          final priorityStr = widget.appointmentData['priority']?.toString().toUpperCase() ?? 'GREEN';
          final String newToken = priorityStr == 'RED' 
              ? 'SOS-${DateTime.now().millisecondsSinceEpoch.toString().substring(10)}'
              : 'Q-${DateTime.now().millisecondsSinceEpoch.toString().substring(10)}';
          
          await FirebaseFirestore.instance.collection('patients').doc(patientId).update({
            'tokenId': newToken,
          });

          await FirebaseFirestore.instance.collection('appointments').doc(widget.appointmentId).update({
            'tokenId': newToken,
          });
        }
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating review: $e'),
            backgroundColor: _emergencyRed,
          ),
        );
      }
    }
    setState(() => _isSubmitting = false);
  }

  @override
  Widget build(BuildContext context) {
    final appt = widget.appointmentData;

    return Scaffold(
      backgroundColor: _deepSurface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0D47A1), Color(0xFF1565C0), Color(0xFF1976D2)],
            ),
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1565C0).withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.manage_search_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'AI Triage Review',
                style: GoogleFonts.manrope(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12.0, top: 8.0, bottom: 8.0),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: IconButton(
                icon: const Icon(
                  Icons.picture_as_pdf_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                tooltip: 'View Prescription PDF',
                onPressed: () {
                  final currentData = Map<String, dynamic>.from(appt);
                  currentData['doctor_opinion'] = _opinionController.text;
                  PdfService.generatePrescriptionPdf(
                    appointmentData: currentData,
                  );
                },
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            20 + MediaQuery.of(context).padding.bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildPatientHeader(appt),
              const SizedBox(height: 24),
              _buildSectionHeader(
                'AI Analysis',
                Icons.auto_awesome_rounded,
                _accentBlue,
              ),
              const SizedBox(height: 12),
              _buildAIAnalysisCard(appt),
              const SizedBox(height: 24),
              _buildSectionHeader(
                "Doctor's Opinion",
                Icons.edit_note_rounded,
                _warningAmber,
              ),
              const SizedBox(height: 12),
              _buildOpinionField(),
              const SizedBox(height: 28),
              _buildSectionHeader(
                'Actions',
                Icons.touch_app_rounded,
                _successGreen,
              ),
              const SizedBox(height: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildActionButton(
                    'Approve Advice',
                    Icons.task_alt_rounded,
                    _successGreen,
                    () => _updateStatus('resolved_remote'),
                  ),
                  const SizedBox(height: 12),
                  _buildActionButton(
                    'Invite to Clinic',
                    Icons.calendar_month_rounded,
                    _accentBlue,
                    () => _updateStatus('confirmed'),
                  ),
                ],
              ),
              if (appt['type'] == 'voice_call') ...[
                const SizedBox(height: 12),
                _buildActionButton(
                  'CALL PATIENT',
                  Icons.phone_rounded,
                  _warningAmber,
                  () async {
                    final phone =
                        appt['patientPhone'] ??
                        appt['patientId']?.replaceAll('voice_', '') ??
                        '';
                    await FlutterPhoneDirectCaller.callNumber(phone);
                  },
                  fullWidth: true,
                ),
              ],
              const SizedBox(height: 12),
              _buildOutlineButton(
                'Reject / Cancel',
                Icons.cancel_outlined,
                _emergencyRed,
                () => _updateStatus('rejected'),
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPatientHeader(Map<String, dynamic> appt) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _accentBlue.withValues(alpha: 0.25),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: _accentBlue.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: _dividerColor.withValues(alpha: 0.5),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _primaryBlue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Text(
                  appt['patientName']?[0] ?? 'P',
                  style: GoogleFonts.manrope(
                    color: _primaryBlue,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            appt['patientName'] ?? 'Unknown',
                            style: GoogleFonts.manrope(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: _textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _buildPriorityBadge(appt['priority']),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Age: ${appt['patientAge'] ?? '--'}  •  History: ${appt['patientHistory'] ?? '--'}',
                      style: GoogleFonts.manrope(
                        color: _textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (appt['type'] == 'voice_call') ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _warningAmber.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _warningAmber.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.phone_rounded, color: _warningAmber, size: 11),
                      const SizedBox(width: 4),
                      Text(
                        'VOICE',
                        style: GoogleFonts.manrope(
                          color: _warningAmber,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          Divider(height: 24, color: _dividerColor),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.sick_rounded, color: _textMuted, size: 14),
              const SizedBox(width: 8),
              Text(
                'Reported Symptoms:',
                style: GoogleFonts.manrope(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: _textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            appt['patientSymptoms'] ?? 'None',
            style: GoogleFonts.manrope(
              color: _textMuted,
              fontSize: 13,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
          ),
          // Display English translation if available and different from original
          if (appt['patientSymptomsEn'] != null &&
              (appt['patientSymptomsEn'] as String).isNotEmpty &&
              appt['patientSymptomsEn'] != appt['patientSymptoms']) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.translate_rounded, color: _accentBlue, size: 14),
                const SizedBox(width: 8),
                Text(
                  'English Translation:',
                  style: GoogleFonts.manrope(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: _textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _accentBlue.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _accentBlue.withValues(alpha: 0.15)),
              ),
              child: Text(
                appt['patientSymptomsEn'] ?? '',
                style: GoogleFonts.manrope(
                  color: _textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
            ),
          ],
          // Display voice transcript if available (for voice calls)
          if (appt['voiceTranscript'] != null &&
              (appt['voiceTranscript'] as String).isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.mic_rounded, color: _warningAmber, size: 14),
                const SizedBox(width: 8),
                Text(
                  'Voice Transcript (Original):',
                  style: GoogleFonts.manrope(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: _textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _warningAmber.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _warningAmber.withValues(alpha: 0.15),
                ),
              ),
              child: Text(
                appt['voiceTranscript'] ?? '',
                style: GoogleFonts.manrope(
                  color: _textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
            ),
          ],
          // Display English voice transcript if available
          if (appt['voiceTranscriptEn'] != null &&
              (appt['voiceTranscriptEn'] as String).isNotEmpty &&
              appt['voiceTranscriptEn'] != appt['voiceTranscript']) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.translate_rounded, color: _accentBlue, size: 14),
                const SizedBox(width: 8),
                Text(
                  'Voice Transcript (English):',
                  style: GoogleFonts.manrope(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: _textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _accentBlue.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _accentBlue.withValues(alpha: 0.15)),
              ),
              child: Text(
                appt['voiceTranscriptEn'] ?? '',
                style: GoogleFonts.manrope(
                  color: _textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 26,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: GoogleFonts.manrope(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _textPrimary,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  Widget _buildAIAnalysisCard(Map<String, dynamic> appt) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _accentBlue.withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: _accentBlue.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAILine(
            appt['type'] == 'voice_call'
                ? Icons.record_voice_over_rounded
                : Icons.tips_and_updates_rounded,
            appt['type'] == 'voice_call'
                ? 'Call Transcript:'
                : 'Suggested Remedy:',
            appt['ai_remedy'],
            _accentBlue,
          ),
          Divider(height: 24, color: _dividerColor),
          _buildAILine(
            appt['type'] == 'voice_call'
                ? Icons.description_outlined
                : Icons.medication_rounded,
            appt['type'] == 'voice_call'
                ? 'Patient Summary:'
                : 'Suggested Medicine:',
            appt['ai_medicine'],
            _successGreen,
          ),
          if (appt['voiceTranscript'] != null &&
              appt['voiceTranscript'].toString().isNotEmpty) ...[
            Divider(height: 24, color: _dividerColor),
            _buildAILine(
              Icons.format_quote_rounded,
              'Raw Voice Transcript:',
              appt['voiceTranscript'],
              _warningAmber,
            ),
          ],
          if (appt['triage_report'] != null &&
              appt['triage_report'].toString().isNotEmpty) ...[
            Divider(height: 24, color: _dividerColor),
            _buildAILine(
              Icons.assignment_rounded,
              'Detailed Triage Report:',
              appt['triage_report'],
              _textMuted,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAILine(IconData icon, String label, dynamic value, Color color) {
    String displayValue = 'N/A';
    if (value is String) {
      displayValue = value;
    } else if (value is List) {
      displayValue = value.join(', ');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          displayValue,
          style: GoogleFonts.manrope(
            color: _textPrimary,
            height: 1.5,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildOpinionField() {
    return Container(
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _dividerColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _dividerColor.withValues(alpha: 0.5),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _opinionController,
        maxLines: 5,
        style: GoogleFonts.manrope(
          color: _textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: 'Enter your medical advice or changes to AI suggestion...',
          hintStyle: GoogleFonts.manrope(color: _textMuted, fontSize: 13),
          filled: true,
          fillColor: _cardSurface,
          prefixIcon: const Padding(
            padding: EdgeInsets.only(left: 14, right: 10, top: 14),
            child: Icon(Icons.edit_note_rounded, color: _accentBlue, size: 22),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 0,
            minHeight: 0,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }

  Widget _buildActionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed, {
    bool fullWidth = false,
  }) {
    return SizedBox(
      width: fullWidth ? double.infinity : null,
      height: 52,
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 2,
          shadowColor: color.withValues(alpha: 0.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        child: _isSubmitting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 17),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      style: GoogleFonts.manrope(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildOutlineButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: _isSubmitting ? null : onPressed,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: color, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 17),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: GoogleFonts.manrope(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriorityBadge(String? priority) {
    Color color;
    Color bgColor;
    String label = priority?.toUpperCase() ?? 'GREEN';

    switch (label) {
      case 'RED':
        color = _emergencyRed;
        bgColor = const Color(0xFFFFEBEE);
        break;
      case 'YELLOW':
        color = _warningAmber;
        bgColor = const Color(0xFFFFF7E6);
        break;
      case 'GREEN':
      default:
        color = _successGreen;
        bgColor = const Color(0xFFE8F5E9);
        label = 'GREEN';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.manrope(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _opinionController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}

