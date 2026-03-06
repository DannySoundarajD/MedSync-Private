import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class HIPAADataEntryScreen extends StatefulWidget {
  const HIPAADataEntryScreen({super.key});

  @override
  State<HIPAADataEntryScreen> createState() => _HIPAADataEntryScreenState();
}

class _HIPAADataEntryScreenState extends State<HIPAADataEntryScreen> {
  // ── Teal Palette ──────────────────────────────────────────────────
  static const Color _tealPrimary  = Color(0xFF00897B);
  static const Color _tealDark    = Color(0xFF00695C);
  static const Color _tealDeep    = Color(0xFF004D40);
  static const Color _tealLight   = Color(0xFF4DB6AC);
  static const Color _tealAccent  = Color(0xFF1DE9B6);
  static const Color _bgWhite     = Color(0xFFF5F9F8);
  static const Color _cardWhite   = Color(0xFFFFFFFF);
  static const Color _textPrimary = Color(0xFF1A2E2A);
  static const Color _textMuted   = Color(0xFF9CB0A9);
  static const Color _borderLight = Color(0xFFE0EDEA);
  static const Color _shadowColor = Color(0x0D004D40);

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _patientIdController   = TextEditingController();
  final TextEditingController _patientNameController = TextEditingController();
  final TextEditingController _diagnosisController   = TextEditingController();
  final TextEditingController _testResultsController = TextEditingController();
  final TextEditingController _prescriptionController = TextEditingController();
  final TextEditingController _notesController       = TextEditingController();

  String? _selectedDoctorId;
  String? _selectedDoctorName;
  String? _selectedDoctorSpecialization;
  List<Map<String, dynamic>> _doctors = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadDoctors();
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
    if (!_formKey.currentState!.validate() || _selectedDoctorId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please complete the form')));
      return;
    }
    setState(() => _isLoading = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    try {
      await FirebaseFirestore.instance.collection('medical_records').add({
        'hospitalId':    auth.currentUser?.uid,
        'patientId':     _patientIdController.text,
        'patientName':   _patientNameController.text,
        'doctorId':      _selectedDoctorId,
        'doctorName':    _selectedDoctorName,
        'doctorSpecialization': _selectedDoctorSpecialization,
        'diagnosis':      _diagnosisController.text,
        'testResults':    _testResultsController.text,
        'prescription':   _prescriptionController.text,
        'clinical_notes': _notesController.text,
        'status':         'awaiting_doctor_validation',
        'createdAt':      FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('HIPAA Entry Sent for Doctor Review')));
        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgWhite,
      appBar: _buildTealAppBar(),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // HIPAA Warning Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.shield_rounded, color: Colors.redAccent, size: 18),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'RESTRICTED ACCESS — HIPAA COMPLIANT SYSTEM',
                        style: TextStyle(
                            color: Colors.redAccent,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // ── Patient Identification ──
              _sectionHeader('Patient Identification', Icons.badge_rounded, _tealPrimary),
              const SizedBox(height: 14),
              _hospField(_patientIdController, 'Account ID (Patient ID)', Icons.numbers_rounded),
              const SizedBox(height: 12),
              _hospField(_patientNameController, 'Full Name', Icons.person_rounded),

              const SizedBox(height: 28),

              // ── Clinical Data ──
              _sectionHeader('Clinical Documentation', Icons.medical_information_rounded, _tealPrimary),
              const SizedBox(height: 14),
              _hospField(_diagnosisController, 'Diagnosis (Mandatory)', Icons.biotech_rounded),
              const SizedBox(height: 12),
              _hospField(_testResultsController, 'Test Results', Icons.biotech_outlined, required: false),
              const SizedBox(height: 12),
              _hospField(_prescriptionController, 'Prescription', Icons.medication_rounded, required: false),

              const SizedBox(height: 28),

              // ── Assign Doctor ──
              _sectionHeader('Assign Treating Doctor', Icons.medical_services_rounded, _tealDark),
              const SizedBox(height: 14),
              _tealDropdown(),

              const SizedBox(height: 28),

              // ── HIPAA Vitals ──
              const SizedBox(height: 14),
              _hospField(_notesController, 'Doctor Notes', Icons.edit_note_rounded,
                  maxLines: 4, required: false),

              const SizedBox(height: 28),


              const SizedBox(height: 40),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _submitData,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _tealPrimary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: _tealPrimary.withOpacity(0.5),
                    elevation: 2,
                    shadowColor: _tealPrimary.withOpacity(0.3),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: _isLoading
                      ? const SizedBox(
                          width: 18, height: 18,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.send_rounded, size: 20),
                  label: Text(
                    _isLoading ? 'SUBMITTING...' : 'SUBMIT FOR DOCTOR REVIEW',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, letterSpacing: 0.4),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────

  PreferredSizeWidget _buildTealAppBar() {
    return PreferredSize(
      preferredSize: const Size.fromHeight(kToolbarHeight),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_tealDeep, _tealPrimary, _tealLight],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [BoxShadow(color: Color(0x55004D40), blurRadius: 12, offset: Offset(0, 4))],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.health_and_safety_rounded, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('HIPAA Patient Entry',
                      style: TextStyle(
                          color: Colors.white, fontSize: 18,
                          fontWeight: FontWeight.w700, letterSpacing: 0.4)),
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
          width: 4, height: 22,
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
              color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: color, size: 15),
        ),
        const SizedBox(width: 10),
        Text(title,
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w700,
                color: _textPrimary, letterSpacing: 0.2)),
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
    ValueChanged<String>? onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: enabled ? _cardWhite : _bgWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderLight),
        boxShadow: [
          BoxShadow(color: _shadowColor, blurRadius: 16, offset: const Offset(0, 4)),
          BoxShadow(color: _tealPrimary.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 8)),
        ],
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: type,
        maxLines: maxLines,
        enabled: enabled,
        onChanged: onChanged,
        style: TextStyle(color: enabled ? _textPrimary : _textMuted, fontSize: 14, fontWeight: FontWeight.w500),
        validator: required ? (v) => (v == null || v.isEmpty) ? 'Required' : null : null,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: _textMuted, fontSize: 13),
          prefixIcon: maxLines == 1 ? Icon(icon, color: _tealPrimary, size: 20) : null,
          prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          filled: true,
          fillColor: enabled ? _cardWhite : _bgWhite,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _tealPrimary, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.red)),
          focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.red)),
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: maxLines > 1 ? 16 : 14),
        ),
      ),
    );
  }

  Widget _tealDropdown() {
    return Container(
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderLight),
        boxShadow: [BoxShadow(color: _shadowColor, blurRadius: 16, offset: const Offset(0, 4))],
      ),
      child: DropdownButtonFormField<String>(
        value: _selectedDoctorId,
        dropdownColor: _cardWhite,
        style: const TextStyle(color: _textPrimary, fontSize: 14),
        items: _doctors
            .map((d) => DropdownMenuItem(value: d['uid'] as String, child: Text(d['name'] as String)))
            .toList(),
        onChanged: (v) {
          setState(() {
            _selectedDoctorId   = v;
            final doc = _doctors.firstWhere((d) => d['uid'] == v);
            _selectedDoctorName = doc['name'];
            _selectedDoctorSpecialization = doc['specialization'];
          });
        },
        decoration: InputDecoration(
          hintText: 'Select Reviewing Doctor',
          hintStyle: const TextStyle(color: _textMuted, fontSize: 13),
          prefixIcon: const Icon(Icons.person_search_rounded, color: _tealPrimary, size: 20),
          filled: true,
          fillColor: _cardWhite,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _tealPrimary, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }
}
