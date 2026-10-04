import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DoctorMedicalReviewScreen extends StatefulWidget {
  final String recordId;
  final Map<String, dynamic> recordData;

  const DoctorMedicalReviewScreen({
    super.key,
    required this.recordId,
    required this.recordData,
  });

  @override
  State<DoctorMedicalReviewScreen> createState() =>
      _DoctorMedicalReviewScreenState();
}

class _DoctorMedicalReviewScreenState extends State<DoctorMedicalReviewScreen> {
  late TextEditingController _bpController;
  late TextEditingController _pulseController;
  late TextEditingController _tempController;
  late TextEditingController _spo2Controller;
  late TextEditingController _notesController;
  late TextEditingController _doctorAdviceController;

  bool _isEditing = false;
  bool _isLoading = false;

  // ── Shared Clinical Palette ──────────────────────────────────────
  static const Color _primaryBlue = Color(0xFF1565C0);
  static const Color _accentBlue = Color(0xFF1976D2);
  static const Color _deepSurface = Color(0xFFF0F6FF);
  static const Color _cardSurface = Color(0xFFFFFFFF);
  static const Color _textPrimary = Color(0xFF0D2137);
  static const Color _textMuted = Color(0xFF3D5A73);
  static const Color _successGreen = Color(0xFF2E7D32);
  static const Color _emergencyRed = Color(0xFFC62828);
  static const Color _dividerColor = Color(0xFFBBD6F5);

  @override
  void initState() {
    super.initState();
    final vitals = widget.recordData['vitals'] as Map<String, dynamic>? ?? {};
    _bpController = TextEditingController(text: vitals['blood_pressure'] ?? '');
    _pulseController = TextEditingController(text: vitals['pulse'] ?? '');
    _tempController = TextEditingController(text: vitals['temperature'] ?? '');
    _spo2Controller = TextEditingController(text: vitals['spo2'] ?? '');
    _notesController = TextEditingController(
      text: widget.recordData['clinical_notes'] ?? '',
    );
    _doctorAdviceController = TextEditingController();
  }

  Future<void> _updateStatus(String status) async {
    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance
          .collection('medical_records')
          .doc(widget.recordId)
          .update({
            'status': status,
            'vitals': {
              'blood_pressure': _bpController.text,
              'pulse': _pulseController.text,
              'temperature': _tempController.text,
              'spo2': _spo2Controller.text,
            },
            'clinical_notes': _notesController.text,
            'doctorAdvice': _doctorAdviceController.text,
            'reviewedAt': FieldValue.serverTimestamp(),
          });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Record $status successfully'),
            backgroundColor: status == 'finalized'
                ? _successGreen
                : _emergencyRed,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: _emergencyRed),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _deepSurface,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xFF0D47A1), Color(0xFF1565C0), Color(0xFF1976D2)],
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x441565C0),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.biotech_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Clinical Review',
                      style: GoogleFonts.manrope(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: IconButton(
                      icon: Icon(
                        _isEditing ? Icons.save_rounded : Icons.edit_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      tooltip: _isEditing ? 'Save' : 'Edit Vitals',
                      onPressed: () => setState(() => _isEditing = !_isEditing),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPatientHeader(),
            const SizedBox(height: 24),
            // Display voice call transcripts if available
            if (widget.recordData['voiceTranscript'] != null &&
                (widget.recordData['voiceTranscript'] as String)
                    .isNotEmpty) ...[
              _buildSectionHeader(
                'VOICE CALL TRANSCRIPT',
                Icons.mic_rounded,
                const Color(0xFF6B5B95),
              ),
              const SizedBox(height: 12),
              _buildTranscriptCard(
                title: 'Original Message',
                content: widget.recordData['voiceTranscript'] ?? '',
                language: widget.recordData['detectedLanguage'] ?? 'Unknown',
                color: const Color(0xFF6B5B95),
              ),
              const SizedBox(height: 12),
              if (widget.recordData['voiceTranscriptEn'] != null &&
                  widget.recordData['voiceTranscriptEn'] !=
                      widget.recordData['voiceTranscript'])
                _buildTranscriptCard(
                  title: 'English Translation',
                  content: widget.recordData['voiceTranscriptEn'] ?? '',
                  language: 'en',
                  color: const Color(0xFF2196F3),
                ),
              const SizedBox(height: 24),
            ],
            if (widget.recordData['patientSymptoms'] != null &&
                (widget.recordData['patientSymptoms'] as String)
                    .isNotEmpty) ...[
              _buildSectionHeader(
                'SYMPTOMS',
                Icons.local_hospital_rounded,
                Colors.orange,
              ),
              const SizedBox(height: 12),
              _buildSymptomCard(
                widget.recordData['patientSymptoms'] ?? '',
                'Original',
              ),
              const SizedBox(height: 12),
              if (widget.recordData['patientSymptomsEn'] != null &&
                  widget.recordData['patientSymptomsEn'] !=
                      widget.recordData['patientSymptoms'])
                _buildSymptomCard(
                  widget.recordData['patientSymptomsEn'] ?? '',
                  'English Translation',
                ),
              const SizedBox(height: 24),
            ],
            _buildSectionHeader(
              'VITALS',
              Icons.monitor_heart_rounded,
              _accentBlue,
            ),
            const SizedBox(height: 12),
            _buildVitalsGrid(),
            const SizedBox(height: 24),
            _buildSectionHeader(
              'STAFF CLINICAL NOTES',
              Icons.note_alt_rounded,
              _primaryBlue,
            ),
            const SizedBox(height: 12),
            _buildNotesField(_notesController, enabled: _isEditing),
            const SizedBox(height: 24),
            _buildSectionHeader(
              'DOCTOR ADVICE',
              Icons.rate_review_rounded,
              _successGreen,
            ),
            const SizedBox(height: 12),
            _buildNotesField(
              _doctorAdviceController,
              enabled: true,
              hint: 'Enter your comments or required corrections here...',
            ),
            const SizedBox(height: 32),
            if (_isLoading)
              const Center(
                child: CircularProgressIndicator(
                  color: _accentBlue,
                  strokeWidth: 2.5,
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: _buildOutlineButton(
                      'Reject & Reupload',
                      Icons.cancel_outlined,
                      _emergencyRed,
                      () => _updateStatus('rejected_needs_reupload'),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _buildActionButton(
                      'Approve & Finalize',
                      Icons.task_alt_rounded,
                      _successGreen,
                      () => _updateStatus('finalized'),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildPatientHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _successGreen.withValues(alpha: 0.25),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: _successGreen.withValues(alpha: 0.07),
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
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: _successGreen.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              widget.recordData['patientName']?[0] ?? 'P',
              style: GoogleFonts.manrope(
                color: _successGreen,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.recordData['patientName'] ?? 'Unknown',
                  style: GoogleFonts.manrope(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(Icons.badge_rounded, color: _textMuted, size: 12),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'ID: ${widget.recordData['patientId'] ?? 'N/A'}',
                        style: GoogleFonts.manrope(
                          color: _textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: _successGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _successGreen.withValues(alpha: 0.25)),
            ),
            child: Text(
              'AWAITING\nREVIEW',
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(
                color: _successGreen,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                height: 1.3,
              ),
            ),
          ),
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
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.manrope(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _textPrimary,
              letterSpacing: 0.5,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildVitalsGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 2.8,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      children: [
        _buildVitalInput(
          'Blood Pressure',
          _bpController,
          Icons.monitor_heart_rounded,
          _emergencyRed,
        ),
        _buildVitalInput(
          'Pulse (bpm)',
          _pulseController,
          Icons.favorite_rounded,
          const Color(0xFFC62828),
        ),
        _buildVitalInput(
          'Temperature',
          _tempController,
          Icons.thermostat_rounded,
          _accentBlue,
        ),
        _buildVitalInput(
          'SpO₂ (%)',
          _spo2Controller,
          Icons.bloodtype_rounded,
          _successGreen,
        ),
      ],
    );
  }

  Widget _buildVitalInput(
    String label,
    TextEditingController controller,
    IconData icon,
    Color color,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        readOnly: !_isEditing,
        style: GoogleFonts.manrope(
          fontSize: 13,
          color: _textPrimary,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.manrope(
            color: _textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
          prefixIcon: Icon(icon, size: 16, color: color),
          border: InputBorder.none,
          filled: true,
          fillColor: Colors.transparent,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 10,
          ),
          disabledBorder: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildNotesField(
    TextEditingController controller, {
    bool enabled = true,
    String? hint,
  }) {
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
      child: TextFormField(
        controller: controller,
        readOnly: !enabled,
        maxLines: 4,
        style: GoogleFonts.manrope(
          color: _textPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w500,
          height: 1.5,
        ),
        decoration: InputDecoration(
          hintText: hint ?? 'Clinical notes...',
          hintStyle: GoogleFonts.manrope(
            color: _textMuted.withValues(alpha: 0.7),
            fontSize: 13,
          ),
          border: InputBorder.none,
          filled: true,
          fillColor: Colors.transparent,
          contentPadding: const EdgeInsets.all(16),
          disabledBorder: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildTranscriptCard({
    required String title,
    required String content,
    required String language,
    required Color color,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      title,
                      style: GoogleFonts.manrope(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      language.toUpperCase(),
                      style: GoogleFonts.manrope(
                        color: color,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              content,
              style: GoogleFonts.manrope(
                color: _textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSymptomCard(String content, String type) {
    final isTranslation = type.contains('Translation');
    final color = isTranslation ? const Color(0xFF2196F3) : Colors.orange;

    return Container(
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isTranslation
                      ? Icons.translate_rounded
                      : Icons.warning_amber_rounded,
                  color: color,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    type,
                    style: GoogleFonts.manrope(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              content,
              style: GoogleFonts.manrope(
                color: _textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 2,
          shadowColor: color.withValues(alpha: 0.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: 4),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: GoogleFonts.manrope(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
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
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: color, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 4),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: GoogleFonts.manrope(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _bpController.dispose();
    _pulseController.dispose();
    _tempController.dispose();
    _spo2Controller.dispose();
    _notesController.dispose();
    _doctorAdviceController.dispose();
    super.dispose();
  }
}
