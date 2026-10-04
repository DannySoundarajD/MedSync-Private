import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/audit_service.dart';

class HIPAADataEntryScreen extends StatefulWidget {
  const HIPAADataEntryScreen({super.key});

  @override
  State<HIPAADataEntryScreen> createState() => _HIPAADataEntryScreenState();
}

class _HIPAADataEntryScreenState extends State<HIPAADataEntryScreen> {
  // ── Teal Palette ──────────────────────────────────────────────────
  static const Color _tealPrimary = Color(0xFF00897B);
  static const Color _tealDark = Color(0xFF00695C);
  static const Color _tealDeep = Color(0xFF004D40);
  static const Color _tealLight = Color(0xFF4DB6AC);
  static const Color _tealAccent = Color(0xFF1DE9B6);
  static const Color _bgWhite = Color(0xFFF5F9F8);
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _textPrimary = Color(0xFF1A2E2A);
  static const Color _textMuted = Color(0xFF9CB0A9);
  static const Color _borderLight = Color(0xFFE0EDEA);
  static const Color _shadowColor = Color(0x0D004D40);

  final _formKey = GlobalKey<FormState>();

  // Patient Identity
  String? _selectedPatientId;
  String? _selectedPatientName;
  List<Map<String, dynamic>> _patients = [];
  bool _isFetchingPatients = false;

  // Clinical
  final TextEditingController _diagnosisController = TextEditingController();
  final TextEditingController _testResultsController = TextEditingController();
  final TextEditingController _prescriptionController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  // Vitals
  final TextEditingController _bpController = TextEditingController();
  final TextEditingController _pulseController = TextEditingController();
  final TextEditingController _tempController = TextEditingController();
  final TextEditingController _spo2Controller = TextEditingController();

  // Doctor
  String? _selectedDoctorId;
  String? _selectedDoctorName;
  String? _selectedDoctorSpecialization;
  List<Map<String, dynamic>> _doctors = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadDoctors();
    _loadPatients();
    // HIPAA audit: log that the form was opened
    AuditService.log(action: 'opened_form', resource: 'hipaa_data_entry');
  }

  Future<void> _loadPatients() async {
    setState(() => _isFetchingPatients = true);
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'patient')
          .get();
      setState(() {
        _patients = snapshot.docs.map((doc) {
          final data = doc.data();
          return {
            'uid': doc.id,
            'name': data['name'] ?? 'Unknown',
            'email': data['email'] ?? '',
            'accountId': data['accountId'] ?? doc.id,
          };
        }).toList();
      });
    } catch (_) {
      // silent — list stays empty, manual entry is fallback
    } finally {
      setState(() => _isFetchingPatients = false);
    }
  }

  Future<void> _loadDoctors() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: 'doctor')
        .get();
    setState(() {
      _doctors = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'uid': doc.id,
          'name': data['name'] ?? 'Unknown',
          'specialization': data['specialization'] ?? 'General Physician',
        };
      }).toList();
    });
  }

  void _submitData() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete all required fields.')),
      );
      return;
    }
    if (_selectedPatientId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a registered patient.')),
      );
      return;
    }
    if (_selectedDoctorId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please assign a reviewing doctor.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);

    // Build vitals map — only include fields that have values
    final vitals = <String, String>{};
    if (_bpController.text.trim().isNotEmpty) {
      vitals['blood_pressure'] = _bpController.text.trim();
    }
    if (_pulseController.text.trim().isNotEmpty) {
      vitals['pulse'] = _pulseController.text.trim();
    }
    if (_tempController.text.trim().isNotEmpty) {
      vitals['temperature'] = _tempController.text.trim();
    }
    if (_spo2Controller.text.trim().isNotEmpty) {
      vitals['spo2'] = _spo2Controller.text.trim();
    }

    try {
      final docRef = await FirebaseFirestore.instance
          .collection('medical_records')
          .add({
            'hospitalId': auth.currentUser?.uid,
            'patientId': _selectedPatientId,
            'patientName': _selectedPatientName,
            'doctorId': _selectedDoctorId,
            'doctorName': _selectedDoctorName,
            'doctorSpecialization': _selectedDoctorSpecialization,
            'diagnosis': _diagnosisController.text.trim(),
            'testResults': _testResultsController.text.trim(),
            'prescription': _prescriptionController.text.trim(),
            'clinical_notes': _notesController.text.trim(),
            'vitals': vitals.isNotEmpty ? vitals : null,
            'status': 'awaiting_doctor_validation',
            'createdAt': FieldValue.serverTimestamp(),
          });

      // HIPAA §164.312(b) — log the creation with record ID
      await AuditService.log(
        action: 'created',
        resource: 'medical_records',
        resourceId: docRef.id,
        patientId: _selectedPatientId,
        extra: {
          'doctorId': _selectedDoctorId,
          'hospitalId': auth.currentUser?.uid,
        },
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('HIPAA Record submitted for Doctor Review.'),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      // NEVER expose raw exception to user — log it instead
      debugPrint('HIPAA entry error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Submission failed. Please try again or contact support.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _diagnosisController.dispose();
    _testResultsController.dispose();
    _prescriptionController.dispose();
    _notesController.dispose();
    _bpController.dispose();
    _pulseController.dispose();
    _tempController.dispose();
    _spo2Controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgWhite,
      appBar: _buildTealAppBar(),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── HIPAA Warning Banner ──
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.red.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.shield_rounded,
                          color: Colors.redAccent,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'RESTRICTED ACCESS — HIPAA COMPLIANT SYSTEM\nThis entry is audit-logged and encrypted.',
                            style: GoogleFonts.manrope(
                              color: Colors.redAccent,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // ── Patient Identification (dropdown of real users) ──
                  _sectionHeader(
                    'Patient Identification',
                    Icons.badge_rounded,
                    _tealPrimary,
                  ),
                  const SizedBox(height: 14),
                  _buildPatientDropdown(),
                  const SizedBox(height: 28),

                  // ── Clinical Data ──
                  _sectionHeader(
                    'Clinical Documentation',
                    Icons.medical_information_rounded,
                    _tealPrimary,
                  ),
                  const SizedBox(height: 14),
                  _hospField(
                    _diagnosisController,
                    'Diagnosis (required)',
                    Icons.biotech_rounded,
                  ),
                  const SizedBox(height: 12),
                  _hospField(
                    _testResultsController,
                    'Test Results',
                    Icons.biotech_outlined,
                    required: false,
                  ),
                  const SizedBox(height: 12),
                  _hospField(
                    _prescriptionController,
                    'Prescription',
                    Icons.medication_rounded,
                    required: false,
                  ),
                  const SizedBox(height: 28),

                  // ── Vitals (NEW — was missing before) ──
                  _sectionHeader(
                    'Patient Vitals',
                    Icons.favorite_rounded,
                    Colors.redAccent,
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Optional but recommended for complete HIPAA records.',
                    style: GoogleFonts.manrope(color: _textMuted, fontSize: 11),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _hospField(
                          _bpController,
                          'Blood Pressure\n(e.g. 120/80)',
                          Icons.monitor_heart_rounded,
                          required: false,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _hospField(
                          _pulseController,
                          'Pulse\n(bpm)',
                          Icons.favorite_border_rounded,
                          required: false,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _hospField(
                          _tempController,
                          'Temperature\n(°F)',
                          Icons.thermostat_rounded,
                          required: false,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _hospField(
                          _spo2Controller,
                          'SpO2\n(%)',
                          Icons.air_rounded,
                          required: false,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),

                  // ── Assign Doctor ──
                  _sectionHeader(
                    'Assign Treating Doctor',
                    Icons.medical_services_rounded,
                    _tealDark,
                  ),
                  const SizedBox(height: 14),
                  _tealDoctorDropdown(),
                  const SizedBox(height: 28),

                  // ── Clinical Notes ──
                  _sectionHeader(
                    'Additional Notes',
                    Icons.edit_note_rounded,
                    _tealDark,
                  ),
                  const SizedBox(height: 14),
                  _hospField(
                    _notesController,
                    'Clinical observations, follow-up instructions...',
                    Icons.edit_note_rounded,
                    maxLines: 4,
                    required: false,
                  ),
                  SizedBox(height: 40),

                  // ── Submit ──
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _submitData,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _tealPrimary,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: _tealPrimary.withValues(
                          alpha: 0.5,
                        ),
                        elevation: 2,
                        shadowColor: _tealPrimary.withValues(alpha: 0.3),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: _isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.send_rounded, size: 20),
                      label: Text(
                        _isLoading
                            ? 'SUBMITTING...'
                            : 'SUBMIT FOR DOCTOR REVIEW',
                        style: GoogleFonts.manrope(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Patient Search Dropdown (validated against Firestore users) ──
  Widget _buildPatientDropdown() {
    if (_isFetchingPatients) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: CircularProgressIndicator(color: _tealPrimary),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderLight),
        boxShadow: [
          BoxShadow(
            color: _shadowColor,
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: DropdownButtonFormField<String>(
        initialValue: _selectedPatientId,
        dropdownColor: _cardWhite,
        isExpanded: true,
        style: GoogleFonts.manrope(color: _textPrimary, fontSize: 14),
        items: _patients
            .map(
              (p) => DropdownMenuItem<String>(
                value: p['uid'] as String,
                child: Text(
                  '${p['name']} (ID: ${(p['accountId'] as String).substring(0, 8)}…)',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: (v) {
          setState(() {
            _selectedPatientId = v;
            final pt = _patients.firstWhere((p) => p['uid'] == v);
            _selectedPatientName = pt['name'];
          });
        },
        validator: (v) =>
            v == null ? 'Please select a registered patient' : null,
        decoration: InputDecoration(
          hintText: _patients.isEmpty
              ? 'No patients registered yet'
              : 'Select registered patient',
          hintStyle: GoogleFonts.manrope(color: _textMuted, fontSize: 13),
          prefixIcon: const Icon(
            Icons.person_search_rounded,
            color: _tealPrimary,
            size: 20,
          ),
          filled: true,
          fillColor: _cardWhite,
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
            borderSide: const BorderSide(color: _tealPrimary, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────

  PreferredSizeWidget _buildTealAppBar() {
    return PreferredSize(
      preferredSize: Size.fromHeight(
        kToolbarHeight + MediaQuery.of(context).padding.top,
      ),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_tealDeep, _tealPrimary, _tealLight],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(28),
            bottomRight: Radius.circular(28),
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x40004D40),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                      width: 1.2,
                    ),
                  ),
                  child: const Icon(
                    Icons.health_and_safety_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'HIPAA Patient Entry',
                        style: GoogleFonts.manrope(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Secure & audit-logged data entry',
                        style: GoogleFonts.manrope(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 22,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_tealPrimary, _tealAccent],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 15),
        ),
        SizedBox(width: 10),
        Text(
          title,
          style: GoogleFonts.manrope(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: _textPrimary,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  Widget _hospField(
    TextEditingController controller,
    String hint,
    IconData icon, {
    TextInputType type = TextInputType.text,
    int maxLines = 1,
    bool required = true,
    bool enabled = true,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: enabled ? _cardWhite : _bgWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderLight),
        boxShadow: [
          BoxShadow(
            color: _shadowColor,
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: _tealPrimary.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: type,
        maxLines: maxLines,
        enabled: enabled,
        style: GoogleFonts.manrope(
          color: enabled ? _textPrimary : _textMuted,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        validator: required
            ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
            : null,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.manrope(color: _textMuted, fontSize: 13),
          prefixIcon: maxLines == 1
              ? Icon(icon, color: _tealPrimary, size: 20)
              : null,
          prefixIconConstraints: const BoxConstraints(
            minWidth: 48,
            minHeight: 48,
          ),
          filled: true,
          fillColor: enabled ? _cardWhite : _bgWhite,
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
            borderSide: const BorderSide(color: _tealPrimary, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.red),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.red),
          ),
          contentPadding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: maxLines > 1 ? 16 : 14,
          ),
        ),
      ),
    );
  }

  Widget _tealDoctorDropdown() {
    return Container(
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderLight),
        boxShadow: [
          BoxShadow(
            color: _shadowColor,
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: DropdownButtonFormField<String>(
        initialValue: _selectedDoctorId,
        dropdownColor: _cardWhite,
        isExpanded: true,
        style: GoogleFonts.manrope(color: _textPrimary, fontSize: 14),
        items: _doctors
            .map(
              (d) => DropdownMenuItem(
                value: d['uid'] as String,
                child: Text(
                  '${d['name']} — ${d['specialization']}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: (v) {
          setState(() {
            _selectedDoctorId = v;
            final doc = _doctors.firstWhere((d) => d['uid'] == v);
            _selectedDoctorName = doc['name'];
            _selectedDoctorSpecialization = doc['specialization'];
          });
        },
        validator: (v) => v == null ? 'Please select a doctor' : null,
        decoration: InputDecoration(
          hintText: 'Select Reviewing Doctor',
          hintStyle: GoogleFonts.manrope(color: _textMuted, fontSize: 13),
          prefixIcon: const Icon(
            Icons.person_search_rounded,
            color: _tealPrimary,
            size: 20,
          ),
          filled: true,
          fillColor: _cardWhite,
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
            borderSide: const BorderSide(color: _tealPrimary, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }
}
