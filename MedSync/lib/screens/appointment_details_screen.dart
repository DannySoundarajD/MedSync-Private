import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/patient_model.dart';
import '../services/pdf_service.dart';
import 'token_confirmation_screen.dart';

class AppointmentDetailsScreen extends StatelessWidget {
  final Map<String, dynamic> appt;
  final String appointmentId;

  const AppointmentDetailsScreen({
    super.key,
    required this.appt,
    required this.appointmentId,
  });

  // Patient Lavender Palette
  static const Color _lavenderDeep = Color(0xFF5B3FA0);
  static const Color _lavenderMid = Color(0xFF7355B8);
  static const Color _lavenderLight = Color(0xFFC4B8E3);
  static const Color _lavenderPale = Color(0xFFEDE8F7);
  static const Color _white = Colors.white;
  static const Color _textPrimary = Color(0xFF1E1640);
  static const Color _textTertiary = Color(0xFF8D80AC);
  static const Color _successGreen = Color(0xFF2EA66A);
  static const Color _warningAmber = Color(0xFFE08A18);
  static const Color _infoBlue = Color(0xFF4A7FCC);
  static const Color _errorRed = Color(0xFFC44D4D);
  static const Color _lavenderBg = Color(0xFFF3F0FA);

  String _ensureString(dynamic value) {
    if (value == null) return '';
    if (value is String) return value;
    return value.toString();
  }

  void _openTokenConfirmation(BuildContext context, DateTime appointmentTime) async {
    final String tokenId = _ensureString(appt['tokenId']);
    if (tokenId.isEmpty) return;

    final String patientId = _ensureString(appt['patientId']);
    PatientDetails? patient;

    if (patientId.isNotEmpty) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('patients')
            .doc(patientId)
            .get();
        if (doc.exists && doc.data() != null) {
          final data = doc.data()!;
          data['tokenId'] = tokenId;
          patient = PatientDetails.fromJson(data);
        }
      } catch (_) {}
    }

    patient ??= PatientDetails(
      id: patientId,
      name: _ensureString(appt['patientName']).isNotEmpty
          ? _ensureString(appt['patientName'])
          : 'Patient',
      age: (appt['patientAge'] is int) ? appt['patientAge'] as int : 0,
      symptoms: _ensureString(appt['patientSymptoms']),
      history: _ensureString(appt['patientHistory']),
      registrationTime: appointmentTime,
      tokenId: tokenId,
      assignedHospitalId: _ensureString(appt['hospitalId']).isNotEmpty
          ? _ensureString(appt['hospitalId'])
          : null,
    );

    if (context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => TokenConfirmationScreen(patient: patient!),
        ),
      );
    }
  }

  Widget _buildStatusBadge(String? status) {
    Color color = _lavenderDeep;
    Color bgColor = const Color(0xFFEDE8F7);
    String label = 'UNKNOWN';
    IconData icon = Icons.help_outline;

    switch (status) {
      case 'awaiting_review':
        color = _warningAmber;
        bgColor = const Color(0xFFFFF3D6);
        label = 'REVIEW';
        icon = Icons.hourglass_top_rounded;
        break;
      case 'resolved_remote':
        color = _successGreen;
        bgColor = const Color(0xFFD9F2E6);
        label = 'RESOLVED';
        icon = Icons.check_circle_outline_rounded;
        break;
      case 'confirmed':
        color = _infoBlue;
        bgColor = const Color(0xFFDAE8F8);
        label = 'CONFIRMED';
        icon = Icons.verified_outlined;
        break;
      case 'rejected':
        color = _errorRed;
        bgColor = const Color(0xFFF8DADA);
        label = 'CANCELLED';
        icon = Icons.cancel_outlined;
        break;
      default:
        color = _lavenderDeep;
        bgColor = const Color(0xFFEDE8F7);
        label = 'PENDING';
        icon = Icons.pending_outlined;
    }

    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.manrope(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _lavenderPale,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: _lavenderDeep, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: GoogleFonts.manrope(
                  color: _textTertiary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.manrope(
                  color: _textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetailSection({
    required String title,
    required String content,
    bool isHighlighted = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isHighlighted
            ? const Color(0xFFF0EBF9)
            : _lavenderPale.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isHighlighted ? _lavenderMid : _lavenderLight,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: GoogleFonts.manrope(
              color: isHighlighted ? _lavenderDeep : _textTertiary,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            content,
            style: GoogleFonts.manrope(
              color: _textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final canPop = Navigator.canPop(context);

    return Container(
      padding: EdgeInsets.only(
        top: topPadding + 14,
        bottom: 20,
        left: 20,
        right: 20,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF4A2E8F),
            Color(0xFF5B3FA0),
            Color(0xFF7355B8),
          ],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4A2E8F).withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          if (canPop) ...[
            InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _white.withValues(alpha: 0.1),
                    width: 1,
                  ),
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: _white,
                  size: 18,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Appointment Details',
                  style: GoogleFonts.manrope(
                    color: _white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Consultation information and prescription',
                  style: GoogleFonts.manrope(
                    color: _white.withValues(alpha: 0.8),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String status = _ensureString(appt['status']).toLowerCase();
    final bool isInReview = status == 'awaiting_review' || status == 'review';
    final bool isResolved = status == 'resolved_remote' || status == 'resolved';
    final bool isConfirmed = status == 'confirmed';

    final String? timeStr = appt['time']?.toString();
    final DateTime time = timeStr != null && timeStr.isNotEmpty
        ? DateTime.parse(timeStr)
        : DateTime.now();
    final String? endTimeStr = appt['endTime']?.toString();
    final DateTime? endTime = endTimeStr != null && endTimeStr.isNotEmpty
        ? DateTime.parse(endTimeStr)
        : null;

    final String rawDoctorName = _ensureString(appt['doctorName']).trim();
    final String doctorName = rawDoctorName.isNotEmpty
        ? (rawDoctorName.toLowerCase().startsWith('dr.') || rawDoctorName.toLowerCase().startsWith('dr ')
            ? rawDoctorName
            : 'Dr. $rawDoctorName')
        : 'Dr. Doctor';

    return Scaffold(
      backgroundColor: _lavenderBg,
      body: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
          child: Container(
            decoration: BoxDecoration(
              color: _white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: _lavenderDeep.withValues(alpha: 0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ref ID: ${appointmentId.length > 8 ? appointmentId.substring(0, 8) : appointmentId}',
                            style: GoogleFonts.manrope(
                              color: _textTertiary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildStatusBadge(appt['status']?.toString()),
                  ],
                ),
                const SizedBox(height: 18),
                const Divider(color: _lavenderPale),
                const SizedBox(height: 16),

                _buildDetailRow(
                  icon: Icons.person_outline_rounded,
                  label: 'Doctor',
                  value: doctorName,
                ),
                const SizedBox(height: 16),
                _buildDetailRow(
                  icon: Icons.local_hospital_outlined,
                  label: 'Hospital / Clinic',
                  value: _ensureString(appt['hospitalName']).isNotEmpty
                      ? _ensureString(appt['hospitalName'])
                      : 'General Facility',
                ),
                if (!isInReview && !isResolved) ...[
                  const SizedBox(height: 16),
                  _buildDetailRow(
                    icon: Icons.calendar_today_rounded,
                    label: 'Scheduled Time',
                    value: endTime != null
                        ? '${DateFormat('EEEE, dd MMM yyyy').format(time)}\n${DateFormat('hh:mm a').format(time)} - ${DateFormat('hh:mm a').format(endTime)}'
                        : '${DateFormat('EEEE, dd MMM yyyy').format(time)}\n${DateFormat('hh:mm a').format(time)}',
                  ),
                ],

                if (isInReview) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7E6),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _warningAmber.withValues(alpha: 0.4),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3D6),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.hourglass_top_rounded,
                            color: _warningAmber,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'STATUS UPDATE',
                                style: GoogleFonts.manrope(
                                  color: _warningAmber,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Your appointment is under doctor review',
                                style: GoogleFonts.manrope(
                                  color: _textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                if (isResolved) ...[
                  const SizedBox(height: 16),
                  _buildDetailRow(
                    icon: Icons.verified_rounded,
                    label: 'Doctor Approval',
                    value: 'Approved by the Doctor : $doctorName',
                  ),
                ],

                if (_ensureString(appt['tokenId']).isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    'ACTIVE TOKEN',
                    style: GoogleFonts.manrope(
                      color: _textTertiary,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _openTokenConfirmation(context, time),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _lavenderPale.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: _lavenderLight,
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: _white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: _lavenderLight.withValues(alpha: 0.5),
                                  width: 1,
                                ),
                              ),
                              child: const Icon(
                                Icons.qr_code_2_rounded,
                                color: _lavenderDeep,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _ensureString(appt['tokenId']),
                                    style: GoogleFonts.manrope(
                                      color: _textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 17,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Tap to view details',
                                    style: GoogleFonts.manrope(
                                      color: _textTertiary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: _white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.chevron_right_rounded,
                                color: _lavenderDeep,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],

                if (_ensureString(appt['patientSymptoms']).isNotEmpty) ...[
                  const SizedBox(height: 20),
                  _buildDetailSection(
                    title: 'Reported Symptoms',
                    content: _ensureString(appt['patientSymptoms']),
                  ),
                ],

                if (_ensureString(appt['patientHistory']).isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _buildDetailSection(
                    title: 'Medical History',
                    content: _ensureString(appt['patientHistory']),
                  ),
                ],

                if (!isInReview && !isConfirmed) ...[
                  if (_ensureString(appt['ai_remedy']).isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _buildDetailSection(
                      title: 'AI Suggested Home Care',
                      content: _ensureString(appt['ai_remedy']),
                    ),
                  ],

                  if (_ensureString(appt['ai_medicine']).isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _buildDetailSection(
                      title: 'Recommended Medicine',
                      content: _ensureString(appt['ai_medicine']),
                    ),
                  ],
                ],

                if (_ensureString(appt['doctor_opinion']).isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _buildDetailSection(
                    title: 'Doctor\'s Clinical Advice',
                    content: _ensureString(appt['doctor_opinion']),
                    isHighlighted: true,
                  ),
                ],

                if (appt['status'] == 'resolved_remote' ||
                    _ensureString(appt['doctor_opinion']).isNotEmpty) ...[
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        PdfService.generatePrescriptionPdf(
                            appointmentData: appt);
                      },
                      icon: const Icon(Icons.file_download_outlined,
                          color: _white),
                      label: Text(
                        'Download Prescription PDF',
                        style: GoogleFonts.manrope(
                          color: _white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _lavenderDeep,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      ],
    ),
  );
}
}
