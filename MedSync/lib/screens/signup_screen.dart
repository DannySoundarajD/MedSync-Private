import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart' as local_auth;
import '../models/user_model.dart';
import '../theme/app_theme.dart';
import 'main_shell.dart';
import 'login_screen.dart';
import '../utils/constants.dart';
import '../services/auth_service.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  // Common
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Patient Specific
  final _dobController = TextEditingController();
  String _selectedGender = 'Male';
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _pincodeController = TextEditingController();
  final List<String> _selectedConditions = [];
  final _emergencyNameController = TextEditingController();
  final _emergencyRelationController = TextEditingController();
  final _emergencyPhoneController = TextEditingController();
  bool _whatsappEnabled = true;

  // Doctor Specific
  final _degreeController = TextEditingController();
  final _specializationController = TextEditingController();
  String? _selectedSpecialization;
  final _experienceController = TextEditingController();
  final _licenseNoController = TextEditingController();
  final _hospitalsController = TextEditingController();
  final List<String> _selectedConsultationTypes = [];

  // Hospital Specific
  final _regNoController = TextEditingController();
  String _selectedHospitalType = 'Private';
  final _fullAddressController = TextEditingController();
  final _websiteController = TextEditingController();
  final _adminNameController = TextEditingController();
  final _adminDesignationController = TextEditingController();
  final _adminPhoneController = TextEditingController();
  final List<String> _selectedFacilities = [];
  final _bedsController = TextEditingController();
  final _doctorsCountController = TextEditingController();

  UserRole _selectedRole = UserRole.patient;
  bool _obscurePassword = true;
  bool _privacyAccepted = false;
  bool _dataAccessAllowed = false;

  // ── Dynamic Theme Getters ──────────────────────────────────────────
  Color get _primaryColor => switch (_selectedRole) {
    UserRole.patient => const Color(0xFF5B3FA0),
    UserRole.doctor => const Color(0xFF1565C0),
    UserRole.hospital => const Color(0xFF00897B),
  };

  Color get _bgColor => switch (_selectedRole) {
    UserRole.patient => const Color(0xFFF3F0FA),
    UserRole.doctor => const Color(0xFFF0F6FF),
    UserRole.hospital => const Color(0xFFF5F9F8),
  };

  Color get _textPrimary => switch (_selectedRole) {
    UserRole.patient => const Color(0xFF1E1640),
    UserRole.doctor => const Color(0xFF0D2137),
    UserRole.hospital => const Color(0xFF1A2E2A),
  };

  Color get _textSecondary => switch (_selectedRole) {
    UserRole.patient => const Color(0xFF4A3D6E),
    UserRole.doctor => const Color(0xFF1565C0),
    UserRole.hospital => const Color(0xFF5F7B74),
  };

  List<Color> get _bgGradient => switch (_selectedRole) {
    UserRole.patient => [const Color(0xFFEDE8F7), const Color(0xFFF3F0FA)],
    UserRole.doctor => [const Color(0xFFE8F1FF), const Color(0xFFF0F6FF)],
    UserRole.hospital => [const Color(0xFFF0F4F3), const Color(0xFFF5F9F8)],
  };

  // New Doctor Selection for Hospitals
  List<MedSyncUser> _availableDoctors = [];
  final List<String> _selectedDoctorIds = [];
  bool _isFetchingDoctors = false;

  @override
  void initState() {
    super.initState();
    _fetchDoctors();
  }

  Future<void> _fetchDoctors() async {
    setState(() => _isFetchingDoctors = true);
    final doctors = await AuthService().getAllDoctors();
    if (mounted) {
      setState(() {
        _availableDoctors = doctors;
        _isFetchingDoctors = false;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _dobController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pincodeController.dispose();
    _emergencyNameController.dispose();
    _emergencyRelationController.dispose();
    _emergencyPhoneController.dispose();
    _degreeController.dispose();
    _specializationController.dispose();
    _experienceController.dispose();
    _licenseNoController.dispose();
    _hospitalsController.dispose();
    _regNoController.dispose();
    _fullAddressController.dispose();
    _websiteController.dispose();
    _adminNameController.dispose();
    _adminDesignationController.dispose();
    _adminPhoneController.dispose();
    _bedsController.dispose();
    _doctorsCountController.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (!_privacyAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please accept the Privacy Policy')),
      );
      return;
    }

    if (_formKey.currentState!.validate()) {
      final authProvider = Provider.of<local_auth.AuthProvider>(
        context,
        listen: false,
      );

      MedSyncUser? extraData;

      if (_selectedRole == UserRole.patient) {
        extraData = MedSyncUser(
          uid: '',
          email: '',
          name: '',
          role: UserRole.patient,
          phone: _phoneController.text,
          dob: _dobController.text,
          gender: _selectedGender,
          conditions: _selectedConditions,
          address: {
            'city': _cityController.text,
            'state': _stateController.text,
            'pincode': _pincodeController.text,
          },
          emergencyContact: {
            'name': _emergencyNameController.text,
            'relation': _emergencyRelationController.text,
            'phone': _emergencyPhoneController.text,
          },
          whatsappEnabled: _whatsappEnabled,
        );
      } else if (_selectedRole == UserRole.doctor) {
        extraData = MedSyncUser(
          uid: '',
          email: '',
          name: '',
          role: UserRole.doctor,
          phone: _phoneController.text,
          degree: _degreeController.text,
          specialization: _specializationController.text,
          experience: _experienceController.text,
          licenseNo: _licenseNoController.text,
          affiliatedHospitals: _hospitalsController.text
              .split(',')
              .map((e) => e.trim())
              .toList(),
          consultationTypes: _selectedConsultationTypes,
        );
      } else if (_selectedRole == UserRole.hospital) {
        extraData = MedSyncUser(
          uid: '',
          email: '',
          name: '',
          role: UserRole.hospital,
          phone: _phoneController.text,
          regNo: _regNoController.text,
          hospitalType: _selectedHospitalType,
          address: {
            'full': _fullAddressController.text,
            'city': _cityController.text,
            'state': _stateController.text,
            'pincode': _pincodeController.text,
          },
          website: _websiteController.text,
          adminInfo: {
            'name': _adminNameController.text,
            'designation': _adminDesignationController.text,
            'phone': _adminPhoneController.text,
          },
          facilities: _selectedFacilities,
          capacity: {'beds': _bedsController.text},
          relatedDoctorIds: _selectedDoctorIds,
        );
      }

      final success = await authProvider.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        name: _nameController.text.trim(),
        role: _selectedRole,
        userData: extraData,
      );

      if (success && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MainShell()),
        );
      }
    }
  }

  void _goToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _bgGradient,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Form(
                  key: _formKey,
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Image.asset(
                        'assets/logo.png',
                        height: 50,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Create Account',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: _textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  Text(
                    'Join MedSync – Your health, prioritized.',
                    style: TextStyle(
                      color: _textSecondary,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'I am a...',
                    style: TextStyle(
                      color: _textPrimary.withValues(alpha: 0.7),
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _roleCard(
                        UserRole.patient,
                        Icons.person_outline,
                        'Patient',
                      ),
                      const SizedBox(width: 8),
                      _roleCard(
                        UserRole.doctor,
                        Icons.medical_services_outlined,
                        'Doctor',
                      ),
                      const SizedBox(width: 8),
                      _roleCard(
                        UserRole.hospital,
                        Icons.local_hospital_outlined,
                        'Hospital',
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildField(
                    _nameController,
                    'Full Name',
                    Icons.badge_outlined,
                  ),
                  const SizedBox(height: 16),
                  _buildField(
                    _phoneController,
                    'Mobile Number',
                    Icons.phone_android_outlined,
                    TextInputType.phone,
                  ),
                  const SizedBox(height: 16),
                  _buildField(
                    _emailController,
                    'Email (Optional)',
                    Icons.mail_outline,
                    TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    style: TextStyle(color: _textPrimary),
                    validator: (v) =>
                        (v == null || v.length < 6) ? 'Min 6 characters' : null,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      hintText: 'Password / PIN',
                      hintStyle: TextStyle(
                        color: _textPrimary.withValues(alpha: 0.4),
                      ),
                      prefixIcon: Icon(
                        Icons.lock_outline,
                        color: _primaryColor.withValues(alpha: 0.5),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: _primaryColor.withValues(alpha: 0.1),
                          width: 1.5,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: _primaryColor,
                          width: 1.5,
                        ),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: Colors.redAccent,
                          width: 1.5,
                        ),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: Colors.redAccent,
                          width: 1.5,
                        ),
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: _primaryColor.withValues(alpha: 0.4),
                        ),
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Role Specific Section
                  if (_selectedRole == UserRole.patient) _buildPatientForm(),
                  if (_selectedRole == UserRole.doctor) _buildDoctorForm(),
                  if (_selectedRole == UserRole.hospital) _buildHospitalForm(),

                  const SizedBox(height: 24),

                  // Privacy & Consent
                  _buildPrivacySection(),

                  const SizedBox(height: 32),
                  Consumer<local_auth.AuthProvider>(
                    builder: (context, auth, child) {
                      final isEmailTaken =
                          auth.errorMessage ==
                          'This email is already registered.';
                      return Column(
                        children: [
                          if (auth.errorMessage != null) ...[
                            Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.redAccent.withValues(
                                    alpha: 0.4,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: Colors.redAccent,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      auth.errorMessage!,
                                      style: const TextStyle(
                                        color: Colors.redAccent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // If email already taken, offer a one-tap "Sign In Instead" button
                            if (isEmailTaken)
                              TextButton.icon(
                                onPressed: _goToLogin,
                                icon: const Icon(
                                  Icons.login_rounded,
                                  size: 16,
                                  color: AppTheme.primaryColor,
                                ),
                                label: const Text(
                                  'Sign in with this account instead',
                                  style: TextStyle(
                                    color: AppTheme.primaryColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 12),
                          ],
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: auth.isLoading ? null : _signUp,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _primaryColor,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                elevation: 4,
                                shadowColor: _primaryColor.withValues(
                                  alpha: 0.4,
                                ),
                              ),
                              child: auth.isLoading
                                  ? const SizedBox(
                                      height: 22,
                                      width: 22,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text(
                                      'CREATE ACCOUNT',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.2,
                                        fontSize: 16,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: TextButton(
                      onPressed: _goToLogin,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'Already have an account? ',
                              style: TextStyle(color: _textSecondary),
                            ),
                            TextSpan(
                              text: 'Sign In',
                              style: TextStyle(
                                color: _primaryColor,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
      ),
    );
  }

  Widget _buildPatientForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Patient Details',
          style: TextStyle(
            color: _textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildField(
                _dobController,
                'DOB (DD/MM/YYYY)',
                Icons.calendar_today_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Theme(
                data: Theme.of(context).copyWith(canvasColor: Colors.white),
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedGender,
                  style: TextStyle(color: _textPrimary),
                  items: ['Male', 'Female', 'Other']
                      .map(
                        (e) => DropdownMenuItem(
                          value: e,
                          child: Text(e, style: TextStyle(color: _textPrimary)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedGender = v!),
                  decoration: _inputDecoration('Gender'),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildField(
                _cityController,
                'City',
                Icons.location_city_outlined,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildField(_stateController, 'State', Icons.map_outlined),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildField(
                _pincodeController,
                'Pincode',
                Icons.pin_drop_outlined,
                TextInputType.number,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          'Medical Background',
          style: TextStyle(color: _textSecondary, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children:
              [
                'Diabetes',
                'BP',
                'Heart Problem',
                'Asthma',
                'Thyroid',
                'None',
              ].map((cond) {
                final isSelected = _selectedConditions.contains(cond);
                return FilterChip(
                  label: Text(
                    cond,
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.white60,
                    ),
                  ),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        if (cond == 'None') {
                          _selectedConditions.clear();
                        } else {
                          _selectedConditions.remove('None');
                        }
                        _selectedConditions.add(cond);
                      } else {
                        _selectedConditions.remove(cond);
                      }
                    });
                  },
                  backgroundColor: Colors.white,
                  selectedColor: _primaryColor.withValues(alpha: 0.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(
                      color: isSelected
                          ? _primaryColor
                          : _primaryColor.withValues(alpha: 0.1),
                    ),
                  ),
                  checkmarkColor: _primaryColor,
                );
              }).toList(),
        ),
        const SizedBox(height: 24),
        Text(
          'Emergency Contact',
          style: TextStyle(color: _textSecondary, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        _buildField(_emergencyNameController, 'Name', Icons.person_outline),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildField(
                _emergencyRelationController,
                'Relation',
                Icons.family_restroom_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildField(
                _emergencyPhoneController,
                'Phone',
                Icons.phone_outlined,
                TextInputType.phone,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SwitchListTile(
          title: Text(
            'Allow WhatsApp Reminders',
            style: TextStyle(color: _textSecondary, fontSize: 14),
          ),
          value: _whatsappEnabled,
          onChanged: (v) => setState(() => _whatsappEnabled = v),
          activeThumbColor: _primaryColor,
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }

  Widget _buildDoctorForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Professional Details',
          style: TextStyle(
            color: _textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),
        _buildField(
          _degreeController,
          'Medical Degree (MBBS, MD, etc.)',
          Icons.school_outlined,
        ),
        const SizedBox(height: 16),
        Theme(
          data: Theme.of(context).copyWith(canvasColor: Colors.white),
          child: DropdownButtonFormField<String>(
            initialValue: _selectedSpecialization,
            style: TextStyle(color: _textPrimary),
            items: AppConstants.specializations
                .map(
                  (spec) => DropdownMenuItem(
                    value: spec,
                    child: Text(spec, style: TextStyle(color: _textPrimary)),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() {
              _selectedSpecialization = v;
              _specializationController.text = v ?? '';
            }),
            decoration: _inputDecoration('Select Specialization'),
            validator: (v) => v == null ? 'Required' : null,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildField(
                _experienceController,
                'Years of Exp',
                Icons.work_history_outlined,
                TextInputType.number,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildField(
                _licenseNoController,
                'Registration Number',
                Icons.verified_user_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildField(
          _hospitalsController,
          'Affiliated Hospital(s)',
          Icons.business_outlined,
        ),
        const SizedBox(height: 24),
        Text(
          'Consultation Type',
          style: TextStyle(color: _textSecondary, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: ['OPD', 'Emergency', 'Tele'].map((type) {
            final isSelected = _selectedConsultationTypes.contains(type);
            return FilterChip(
              label: Text(
                type,
                style: TextStyle(
                  color: isSelected ? _primaryColor : _textSecondary,
                ),
              ),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  selected
                      ? _selectedConsultationTypes.add(type)
                      : _selectedConsultationTypes.remove(type);
                });
              },
              backgroundColor: Colors.white,
              selectedColor: _primaryColor.withValues(alpha: 0.2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(
                  color: isSelected
                      ? _primaryColor
                      : _primaryColor.withValues(alpha: 0.1),
                ),
              ),
              checkmarkColor: _primaryColor,
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildHospitalForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hospital Info',
          style: TextStyle(
            color: _textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),
        _buildField(
          _regNoController,
          'Registration Number',
          Icons.numbers_outlined,
        ),
        const SizedBox(height: 16),
        Theme(
          data: Theme.of(context).copyWith(canvasColor: Colors.white),
          child: DropdownButtonFormField<String>(
            initialValue: _selectedHospitalType,
            style: TextStyle(color: _textPrimary),
            items: ['Government', 'Private', 'Clinic']
                .map(
                  (e) => DropdownMenuItem(
                    value: e,
                    child: Text(e, style: TextStyle(color: _textPrimary)),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _selectedHospitalType = v!),
            decoration: _inputDecoration('Hospital Type'),
          ),
        ),
        const SizedBox(height: 16),
        _buildField(
          _fullAddressController,
          'Full Address',
          Icons.location_on_outlined,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildField(
                _cityController,
                'City',
                Icons.location_city_outlined,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildField(_stateController, 'State', Icons.map_outlined),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildField(
          _websiteController,
          'Website (Optional)',
          Icons.language_outlined,
          TextInputType.url,
        ),
        const SizedBox(height: 24),
        Text(
          'Admin / Primary Operator',
          style: TextStyle(color: _textSecondary, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        _buildField(
          _adminNameController,
          'Admin Name',
          Icons.admin_panel_settings_outlined,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildField(
                _adminDesignationController,
                'Designation',
                Icons.badge_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildField(
                _adminPhoneController,
                'Admin Mobile',
                Icons.phone_android_outlined,
                TextInputType.phone,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          'Infrastructure',
          style: TextStyle(color: _textSecondary, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: ['OPD', 'Emergency', 'ICU', 'Lab', 'Pharmacy'].map((fac) {
            final isSelected = _selectedFacilities.contains(fac);
            return FilterChip(
              label: Text(
                fac,
                style: TextStyle(
                  color: isSelected ? _primaryColor : _textSecondary,
                ),
              ),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  selected
                      ? _selectedFacilities.add(fac)
                      : _selectedFacilities.remove(fac);
                });
              },
              backgroundColor: Colors.white,
              selectedColor: _primaryColor.withValues(alpha: 0.2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(
                  color: isSelected
                      ? _primaryColor
                      : _primaryColor.withValues(alpha: 0.1),
                ),
              ),
              checkmarkColor: _primaryColor,
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildField(
                _bedsController,
                'Beds Count',
                Icons.bed_outlined,
                TextInputType.number,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildField(
                _doctorsCountController,
                'Total Doctors',
                Icons.group_outlined,
                TextInputType.number,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          'Linked Doctors',
          style: TextStyle(color: _textSecondary, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        if (_isFetchingDoctors)
          const Center(child: CircularProgressIndicator())
        else if (_availableDoctors.isEmpty)
          Text(
            'No doctors found to link.',
            style: TextStyle(
              color: _textSecondary.withValues(alpha: 0.5),
              fontSize: 13,
            ),
          )
        else
          Wrap(
            spacing: 8,
            children: _availableDoctors.map((doc) {
              final isSelected = _selectedDoctorIds.contains(doc.uid);
              return FilterChip(
                label: Text(doc.name),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    selected
                        ? _selectedDoctorIds.add(doc.uid)
                        : _selectedDoctorIds.remove(doc.uid);
                  });
                },
                backgroundColor: Colors.white,
                selectedColor: _primaryColor.withValues(alpha: 0.2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(
                    color: isSelected
                        ? _primaryColor
                        : _primaryColor.withValues(alpha: 0.1),
                  ),
                ),
                checkmarkColor: _primaryColor,
              );
            }).toList(),
          ),
      ],
    );
  }

  Widget _buildPrivacySection() {
    return Column(
      children: [
        CheckboxListTile(
          title: Text(
            'Accept Data Privacy Policy',
            style: TextStyle(
              color: _textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          value: _privacyAccepted,
          onChanged: (v) => setState(() => _privacyAccepted = v!),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          activeColor: _primaryColor,
        ),
        CheckboxListTile(
          title: Text(
            'Allow Doctors to Access Records',
            style: TextStyle(
              color: _textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          value: _dataAccessAllowed,
          onChanged: (v) => setState(() => _dataAccessAllowed = v!),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          activeColor: _primaryColor,
        ),
      ],
    );
  }

  Widget _roleCard(UserRole role, IconData icon, String label) {
    final isSelected = _selectedRole == role;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedRole = role),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected
                ? _primaryColor.withValues(alpha: 0.15)
                : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? _primaryColor
                  : _primaryColor.withValues(alpha: 0.1),
              width: 2,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: _primaryColor.withValues(alpha: 0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [],
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: isSelected
                    ? _primaryColor
                    : _textSecondary.withValues(alpha: 0.4),
                size: 32,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  color: isSelected
                      ? _primaryColor
                      : _textSecondary.withValues(alpha: 0.6),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(
    TextEditingController controller,
    String hint,
    IconData icon, [
    TextInputType type = TextInputType.text,
  ]) {
    return TextFormField(
      controller: controller,
      keyboardType: type,
      style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500),
      validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
      decoration: _inputDecoration(hint, icon: icon),
    );
  }

  InputDecoration _inputDecoration(String hint, {IconData? icon}) {
    return InputDecoration(
      filled: true,
      fillColor: Colors.white,
      hintText: hint,
      hintStyle: TextStyle(
        color: _textPrimary.withValues(alpha: 0.4),
        fontSize: 14,
      ),
      prefixIcon: icon != null
          ? Icon(icon, color: _primaryColor.withValues(alpha: 0.5), size: 20)
          : null,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: _primaryColor.withValues(alpha: 0.1),
          width: 1.5,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: _primaryColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }
}
