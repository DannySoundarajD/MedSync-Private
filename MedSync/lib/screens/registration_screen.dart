import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/health_provider.dart';
import '../providers/auth_provider.dart' as local_auth;
import 'triage_chat_screen.dart';

import 'package:google_fonts/google_fonts.dart';
class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _symptomsController = TextEditingController();
  final _historyController = TextEditingController();

  // Patient Lavender Palette (matches PatientProfileScreen and PatientDashboard)
  static const Color _lavenderDeep = Color(0xFF5B3FA0);
  static const Color _lavenderMid = Color(0xFF7355B8);
  static const Color _lavenderLight = Color(0xFFC4B8E3);
  static const Color _lavenderPale = Color(0xFFEDE8F7);
  static const Color _lavenderBg = Color(0xFFF3F0FA);
  static const Color _textPrimary = Color(0xFF1E1640);
  static const Color _textSecondary = Color(0xFF4A3D6E);
  static const Color _textTertiary = Color(0xFF8D80AC);
  static const Color _cardBorder = Color(0xFFDDD5F0);
  static const Color _white = Colors.white;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      if (!mounted) return;
      final auth = Provider.of<local_auth.AuthProvider>(context, listen: false);
      final health = Provider.of<HealthProvider>(context, listen: false);

      // Load from DB like profile screen
      await auth.loadUser();
      await health.loadPatientData();

      if (!mounted) return;

      final user = auth.currentUser;
      final patient = health.currentPatient;

      if (user != null) {
        _nameController.text = user.name.isNotEmpty ? user.name : '';
        // Derive age from DOB if available
        if (user.dob != null && user.dob!.isNotEmpty) {
          final parsed = _parseDob(user.dob!);
          if (parsed != null) {
            final now = DateTime.now();
            int calculatedAge = now.year - parsed.year;
            if (now.month < parsed.month || (now.month == parsed.month && now.day < parsed.day)) {
              calculatedAge--;
            }
            _ageController.text = calculatedAge > 0 ? calculatedAge.toString() : '';
          }
        }
        // Load medical history from user conditions if available
        if (user.conditions != null && user.conditions!.isNotEmpty && user.conditions!.first.isNotEmpty) {
          _historyController.text = user.conditions!.join(', ');
        }
      }

      // Overwrite with patient DB record if exists (more accurate for age/history)
      if (patient != null) {
        if (patient.name.isNotEmpty) _nameController.text = patient.name;
        if (patient.age > 0) _ageController.text = patient.age.toString();
        if (patient.history.isNotEmpty) _historyController.text = patient.history;
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _symptomsController.dispose();
    _historyController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = Provider.of<local_auth.AuthProvider>(context, listen: false);
    final health = Provider.of<HealthProvider>(context, listen: false);
    final user = auth.currentUser;

    final name = _nameController.text.isEmpty ? (user?.name ?? '') : _nameController.text;
    final age = int.tryParse(_ageController.text) ?? 0;
    final history = _historyController.text.isEmpty ? (user?.conditions?.join(', ') ?? '') : _historyController.text;

    await health.registerPatient(
      name: name,
      age: age,
      symptoms: _symptomsController.text,
      history: history,
    );

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => TriageChatScreen(
            initialSymptoms: _symptomsController.text,
            age: age,
            history: history,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 720;

    return Scaffold(
      backgroundColor: _lavenderBg,
      body: SafeArea(
        child: Row(
          children: [
            // Left decorative / brand panel on desktop/web
            if (isWide)
              Expanded(
                flex: 1,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF4A2E8F), Color(0xFF5B3FA0), Color(0xFF7355B8)],
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 60),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset('assets/logo.png', height: 100, fit: BoxFit.contain),
                        SizedBox(height: 32),
                        Text(
                          'Smart Healthcare\nDigital Ecosystem',
                          style: GoogleFonts.manrope(
                            fontSize: 36,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: -1.5,
                            height: 1.1,
                          ),
                        ),
                        SizedBox(height: 16),
                        Text(
                          'AI-driven symptom analysis, specialist matching, and secure clinical workflows — all from your browser.',
                          style: GoogleFonts.manrope(
                            color: Colors.white.withAlpha(180),
                            fontSize: 16,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            // Form area
            Expanded(
              flex: isWide ? 1 : 1,
              child: Container(
                color: _lavenderBg,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: isWide ? 560 : double.infinity,
                        minHeight: isWide ? MediaQuery.of(context).size.height - 64 : 0,
                      ),
                      child: isWide
                          ? Center(child: _buildForm(context))
                          : _buildForm(context),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            children: [
              if (!MediaQuery.of(context).size.width.isNaN && MediaQuery.of(context).size.width < 720)
                Image.asset('assets/logo.png', height: 48, fit: BoxFit.contain),
              if (MediaQuery.of(context).size.width < 720) SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Book Appointment',
                  style: GoogleFonts.manrope(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: _textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            'Register your symptoms and we will match you with the right specialist.',
            style: GoogleFonts.manrope(
              color: _textSecondary,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 32),

          // Form fields
          _buildField(
            label: 'Full Name',
            hint: 'Enter your full name',
            icon: Icons.person_outline_rounded,
            controller: _nameController,
            validator: (v) => (v == null || v.isEmpty) ? 'Please enter your name' : null,
          ),
          const SizedBox(height: 20),
          _buildField(
            label: 'Age',
            hint: 'Your age',
            icon: Icons.cake_outlined,
            controller: _ageController,
            keyboardType: TextInputType.number,
            validator: (v) => (v == null || v.isEmpty) ? 'Please enter your age' : null,
          ),
          const SizedBox(height: 20),
          _buildField(
            label: 'Current Symptoms',
            hint: 'Fever, cough, chest pain, headache...',
            icon: Icons.medical_services_outlined,
            controller: _symptomsController,
            maxLines: 4,
            validator: (v) => (v == null || v.isEmpty) ? 'Please describe your symptoms' : null,
          ),
          const SizedBox(height: 20),
          _buildField(
            label: 'Medical History (Optional)',
            hint: 'Diabetes, hypertension, previous surgeries...',
            icon: Icons.history_rounded,
            controller: _historyController,
            maxLines: 3,
          ),

          SizedBox(height: 36),

          Consumer<HealthProvider>(
            builder: (context, health, child) {
              return Container(
                width: double.infinity,
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF5B3FA0), Color(0xFF7355B8)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _lavenderDeep.withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: health.isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    disabledBackgroundColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: health.isLoading
                      ? SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'ANALYZE SYMPTOMS',
                              style: GoogleFonts.manrope(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                letterSpacing: 0.5,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded, size: 20, color: Colors.white),
                          ],
                        ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildField({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.manrope(
            fontWeight: FontWeight.w600,
            color: _textPrimary,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          validator: validator,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            hintText: hint,
            prefixIcon: Icon(icon, color: _lavenderDeep),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: _cardBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: _cardBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF5B3FA0), width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.redAccent),
            ),
          ),
        ),
      ],
    );
  }
}

DateTime? _parseDob(String raw) {
  final s = raw.trim();
  final parts = s.split(RegExp(r'[-/.]'));
  if (parts.length != 3) return null;
  int? a = int.tryParse(parts[0]);
  int? b = int.tryParse(parts[1]);
  int? c = int.tryParse(parts[2]);
  if (a == null || b == null || c == null) return null;
  int year, month, day;
  if (a > 31) {
    year = a; month = b; day = c;
  } else if (c > 31) {
    year = c;
    if (a > 12) { day = a; month = b; } else { month = a; day = b; }
  } else {
    return null;
  }
  try { return DateTime(year, month, day); } catch (_) { return null; }
}




