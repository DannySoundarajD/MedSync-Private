import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/auth_provider.dart' as local_auth;
import '../models/user_model.dart';
import '../theme/app_theme.dart';
import '../utils/constants.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  // ── Doctor Clinical Palette ──────────────────────────────────────
  static const Color _primaryBlue = Color(0xFF1565C0);
  static const Color _accentBlue = Color(0xFF1976D2);
  static const Color _deepSurface = Color(0xFFF0F6FF);
  static const Color _cardSurface = Color(0xFFFFFFFF);
  static const Color _textPrimary = Color(0xFF0D2137);
  static const Color _textMuted = Color(0xFF3D5A73);
  static const Color _successGreen = Color(0xFF2E7D32);
  static const Color _dividerColor = Color(0xFFBBD6F5);

  // ── Hospital Teal Palette ────────────────────────────────────────
  static const Color _tealPrimary = Color(0xFF00897B);
  static const Color _tealDark = Color(0xFF00695C);
  static const Color _tealDeep = Color(0xFF004D40);
  static const Color _tealLight = Color(0xFF4DB6AC);
  static const Color _tealAccent = Color(0xFF1DE9B6);
  static const Color _hBgWhite = Color(0xFFF5F9F8);
  static const Color _hCardWhite = Color(0xFFFFFFFF);
  static const Color _hTextPrimary = Color(0xFF1A2E2A);
  static const Color _hTextMuted = Color(0xFF9CB0A9);
  static const Color _hBorderLight = Color(0xFFE0EDEA);
  static const Color _hShadow = Color(0x0D004D40);

  // ── Patient Lavender Palette (mirrors PatientDashboardScreen) ────
  static const Color _lavenderDeep = Color(0xFF5B3FA0);
  static const Color _lavenderLight = Color(0xFFC4B8E3);
  static const Color _lavenderPale = Color(0xFFEDE8F7);
  static const Color _lavenderBg = Color(0xFFF3F0FA);
  static const Color _pCardBorder = Color(0xFFDDD5F0);
  static const Color _pTextPrimary = Color(0xFF1E1640);
  static const Color _pTextTertiary = Color(0xFF8D80AC);

  // Common
  late TextEditingController _nameController;
  late TextEditingController _phoneController;

  // Patient Specific
  late TextEditingController _dobController;
  String _selectedGender = 'Male';
  late TextEditingController _cityController;
  late TextEditingController _stateController;
  late TextEditingController _pincodeController;
  List<String> _selectedConditions = [];
  late TextEditingController _emergencyNameController;
  late TextEditingController _emergencyRelationController;
  late TextEditingController _emergencyPhoneController;
  bool _whatsappEnabled = true;

  // Doctor Specific
  late TextEditingController _degreeController;
  late TextEditingController _specializationController;
  late TextEditingController _experienceController;
  late TextEditingController _licenseNoController;
  late TextEditingController _hospitalsController;
  List<String> _selectedConsultationTypes = [];
  String? _selectedSpecialization;

  // Hospital Specific
  late TextEditingController _regNoController;
  String _selectedHospitalType = 'Private';
  late TextEditingController _fullAddressController;
  late TextEditingController _websiteController;
  late TextEditingController _adminNameController;
  late TextEditingController _adminDesignationController;
  late TextEditingController _adminPhoneController;
  List<String> _selectedFacilities = [];
  late TextEditingController _bedsController;
  late TextEditingController _doctorsCountController;

  @override
  void initState() {
    super.initState();
    final user = Provider.of<local_auth.AuthProvider>(
      context,
      listen: false,
    ).currentUser!;

    _nameController = TextEditingController(text: user.name);
    _phoneController = TextEditingController(text: user.phone);

    _dobController = TextEditingController(text: user.dob);
    _selectedGender = user.gender ?? 'Male';
    _cityController = TextEditingController(text: user.address?['city']);
    _stateController = TextEditingController(text: user.address?['state']);
    _pincodeController = TextEditingController(text: user.address?['pincode']);
    _selectedConditions = List<String>.from(user.conditions ?? []);
    _emergencyNameController = TextEditingController(
      text: user.emergencyContact?['name'],
    );
    _emergencyRelationController = TextEditingController(
      text: user.emergencyContact?['relation'],
    );
    _emergencyPhoneController = TextEditingController(
      text: user.emergencyContact?['phone'],
    );
    _whatsappEnabled = user.whatsappEnabled ?? true;

    _degreeController = TextEditingController(text: user.degree);
    _specializationController = TextEditingController(
      text: user.specialization,
    );
    _selectedSpecialization =
        AppConstants.specializations.contains(user.specialization)
        ? user.specialization
        : null;
    _experienceController = TextEditingController(text: user.experience);
    _licenseNoController = TextEditingController(text: user.licenseNo);
    _hospitalsController = TextEditingController(
      text: user.affiliatedHospitals?.join(', '),
    );
    _selectedConsultationTypes = List<String>.from(
      user.consultationTypes ?? [],
    );

    _regNoController = TextEditingController(text: user.regNo);
    _selectedHospitalType = user.hospitalType ?? 'Private';
    _fullAddressController = TextEditingController(text: user.address?['full']);
    _websiteController = TextEditingController(text: user.website);
    _adminNameController = TextEditingController(text: user.adminInfo?['name']);
    _adminDesignationController = TextEditingController(
      text: user.adminInfo?['designation'],
    );
    _adminPhoneController = TextEditingController(
      text: user.adminInfo?['phone'],
    );
    _selectedFacilities = List<String>.from(user.facilities ?? []);
    _bedsController = TextEditingController(text: user.capacity?['beds']);
    _doctorsCountController = TextEditingController(
      text: user.capacity?['doctors'],
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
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

  void _save() async {
    if (_formKey.currentState!.validate()) {
      final authProvider = Provider.of<local_auth.AuthProvider>(
        context,
        listen: false,
      );
      final currentUser = authProvider.currentUser!;

      MedSyncUser updatedUser = MedSyncUser(
        uid: currentUser.uid,
        email: currentUser.email,
        role: currentUser.role,
        name: _nameController.text,
        phone: _phoneController.text,
        dob: _dobController.text,
        gender: _selectedGender,
        conditions: _selectedConditions,
        address: {
          'city': _cityController.text,
          'state': _stateController.text,
          'pincode': _pincodeController.text,
          'full': currentUser.role == UserRole.hospital
              ? _fullAddressController.text
              : null,
        },
        emergencyContact: {
          'name': _emergencyNameController.text,
          'relation': _emergencyRelationController.text,
          'phone': _emergencyPhoneController.text,
        },
        whatsappEnabled: _whatsappEnabled,
        degree: _degreeController.text,
        specialization: _specializationController.text,
        experience: _experienceController.text,
        licenseNo: _licenseNoController.text,
        affiliatedHospitals: _hospitalsController.text
            .split(',')
            .map((e) => e.trim())
            .toList(),
        consultationTypes: _selectedConsultationTypes,
        regNo: _regNoController.text,
        hospitalType: _selectedHospitalType,
        facilities: _selectedFacilities,
        adminInfo: {
          'name': _adminNameController.text,
          'designation': _adminDesignationController.text,
          'phone': _adminPhoneController.text,
        },
        capacity: {
          'beds': _bedsController.text,
          'doctors': _doctorsCountController.text,
        },
        website: _websiteController.text,
      );

      final success = await authProvider.updateUser(updatedUser);
      if (success && mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<local_auth.AuthProvider>(context).currentUser!;
    final isDoc = user.role == UserRole.doctor;
    final isHospital = user.role == UserRole.hospital;
    final isPatient = user.role == UserRole.patient;

    Color bgColor;
    PreferredSizeWidget appBarWidget;
    if (isDoc) {
      bgColor = _deepSurface;
      appBarWidget = _buildDoctorAppBar();
    } else if (isHospital) {
      bgColor = _hBgWhite;
      appBarWidget = _buildHospitalAppBar();
    } else if (isPatient) {
      bgColor = _lavenderBg;
      appBarWidget = _buildPatientAppBar();
    } else {
      bgColor = AppTheme.backgroundColor;
      appBarWidget = _buildDefaultAppBar();
    }

    return Scaffold(
      backgroundColor: bgColor,
      appBar: appBarWidget,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Common fields ──
              if (isDoc) ...[
                _docSectionHeader(
                  'Basic Info',
                  Icons.person_rounded,
                  _accentBlue,
                ),
                const SizedBox(height: 12),
                _docField(_nameController, 'Full Name', Icons.person_rounded),
                const SizedBox(height: 12),
                _docField(
                  _phoneController,
                  'Phone Number',
                  Icons.phone_rounded,
                  TextInputType.phone,
                ),
                const SizedBox(height: 28),
              ] else if (isHospital) ...[
                _hospSectionHeader(
                  'Basic Info',
                  Icons.person_rounded,
                  _tealPrimary,
                ),
                const SizedBox(height: 12),
                _hospField(
                  _nameController,
                  'Hospital Name',
                  Icons.local_hospital_rounded,
                ),
                const SizedBox(height: 12),
                _hospField(
                  _phoneController,
                  'Phone Number',
                  Icons.phone_rounded,
                  TextInputType.phone,
                ),
                const SizedBox(height: 28),
              ] else if (isPatient) ...[
                _patSectionHeader('Basic Info', Icons.person_rounded),
                const SizedBox(height: 12),
                _patField(_nameController, 'Full Name', Icons.person_rounded),
                const SizedBox(height: 12),
                _patField(
                  _phoneController,
                  'Phone Number',
                  Icons.phone_rounded,
                  TextInputType.phone,
                ),
                const SizedBox(height: 28),
              ] else ...[
                _buildField(_nameController, 'Full Name', Icons.person_outline),
                const SizedBox(height: 16),
                _buildField(
                  _phoneController,
                  'Phone Number',
                  Icons.phone_android_outlined,
                  TextInputType.phone,
                ),
                const SizedBox(height: 32),
              ],

              // ── Role-specific form ──
              if (user.role == UserRole.patient) _buildPatientForm(),
              if (user.role == UserRole.doctor) _buildDoctorForm(),
              if (user.role == UserRole.hospital) _buildHospitalForm(),

              const SizedBox(height: 32),

              // ── Save Button ──
              SizedBox(
                width: double.infinity,
                height: 54,
                child: isDoc
                    ? ElevatedButton.icon(
                        onPressed: _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryBlue,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shadowColor: _primaryBlue.withValues(alpha: 0.3),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.save_rounded, size: 20),
                        label: Text(
                          'SAVE CHANGES',
                          style: GoogleFonts.manrope(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            letterSpacing: 0.5,
                          ),
                        ),
                      )
                    : isHospital
                    ? ElevatedButton.icon(
                        onPressed: _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _tealPrimary,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shadowColor: _tealPrimary.withValues(alpha: 0.3),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.save_rounded, size: 20),
                        label: Text(
                          'SAVE CHANGES',
                          style: GoogleFonts.manrope(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            letterSpacing: 0.5,
                          ),
                        ),
                      )
                    : isPatient
                    ? ElevatedButton.icon(
                        onPressed: _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _lavenderDeep,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shadowColor: _lavenderDeep.withValues(alpha: 0.35),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.save_rounded, size: 20),
                        label: Text(
                          'SAVE CHANGES',
                          style: GoogleFonts.manrope(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            letterSpacing: 0.5,
                          ),
                        ),
                      )
                    : ElevatedButton(
                        onPressed: _save,
                        child: const Text('SAVE CHANGES'),
                      ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Doctor AppBar ───────────────────────────────────────────────
  PreferredSizeWidget _buildDoctorAppBar() {
    return PreferredSize(
      preferredSize: Size.fromHeight(
        kToolbarHeight + MediaQuery.of(context).padding.top,
      ),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0D47A1), Color(0xFF1565C0), Color(0xFF1976D2)],
          ),
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(28),
            bottomRight: Radius.circular(28),
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x401565C0),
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
                    Icons.edit_rounded,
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
                        'Edit Profile',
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
                        'Update your doctor details',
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
                GestureDetector(
                  onTap: _save,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      'Save',
                      style: GoogleFonts.manrope(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildDefaultAppBar() {
    return AppBar(
      title: const Text('Edit Profile'),
      backgroundColor: AppTheme.backgroundColor,
      actions: [IconButton(icon: const Icon(Icons.check), onPressed: _save)],
    );
  }

  // ─── Patient Lavender AppBar ────────────────────────────────────
  PreferredSizeWidget _buildPatientAppBar() {
    return PreferredSize(
      preferredSize: Size.fromHeight(
        kToolbarHeight + MediaQuery.of(context).padding.top,
      ),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF4A2E8F), Color(0xFF5B3FA0), Color(0xFF7355B8)],
          ),
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(28),
            bottomRight: Radius.circular(28),
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x405B3FA0),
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
                    Icons.edit_rounded,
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
                        'Edit Profile',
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
                        'Update your patient details',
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
                GestureDetector(
                  onTap: _save,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      'Save',
                      style: GoogleFonts.manrope(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Hospital Teal AppBar ────────────────────────────────────────
  PreferredSizeWidget _buildHospitalAppBar() {
    return PreferredSize(
      preferredSize: Size.fromHeight(
        kToolbarHeight + MediaQuery.of(context).padding.top,
      ),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_tealDeep, _tealPrimary, _tealLight],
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
                    Icons.edit_rounded,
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
                        'Edit Profile',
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
                        'Update your hospital details',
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
                GestureDetector(
                  onTap: _save,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      'Save',
                      style: GoogleFonts.manrope(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }


  // ─── Hospital Section Header ─────────────────────────────────────
  Widget _hospSectionHeader(String title, IconData icon, Color color) {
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
        const SizedBox(width: 10),
        Text(
          title,
          style: GoogleFonts.manrope(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: _hTextPrimary,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  // ─── Hospital Input Field ────────────────────────────────────────
  Widget _hospField(
    TextEditingController controller,
    String hint,
    IconData icon, [
    TextInputType type = TextInputType.text,
    bool required = true,
  ]) {
    return Container(
      decoration: BoxDecoration(
        color: _hCardWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _hBorderLight, width: 1),
        boxShadow: [
          BoxShadow(
            color: _hShadow,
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
        style: GoogleFonts.manrope(
          color: _hTextPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        validator: required
            ? (v) => (v == null || v.isEmpty) ? 'Required' : null
            : null,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.manrope(color: _hTextMuted, fontSize: 13),
          prefixIcon: Icon(icon, color: _tealPrimary, size: 20),
          filled: true,
          fillColor: _hCardWhite,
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
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  // ─── Hospital Dropdown ───────────────────────────────────────────
  Widget _hospDropdown<T>({
    required T? value,
    required List<T> items,
    required String hint,
    required IconData icon,
    required void Function(T?) onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _hCardWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _hBorderLight, width: 1),
        boxShadow: [
          BoxShadow(
            color: _hShadow,
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: DropdownButtonFormField<T>(
        initialValue: value,
        dropdownColor: _hCardWhite,
        style: GoogleFonts.manrope(
          color: _hTextPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        items: items
            .map((e) => DropdownMenuItem(value: e, child: Text(e.toString())))
            .toList(),
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.manrope(color: _hTextMuted, fontSize: 13),
          prefixIcon: Icon(icon, color: _tealPrimary, size: 20),
          filled: true,
          fillColor: _hCardWhite,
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

  // ─── Doctor Section Header ───────────────────────────────────────
  Widget _docSectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 24,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 15),
        ),
        const SizedBox(width: 10),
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

  // ─── Doctor Input Field ──────────────────────────────────────────
  Widget _docField(
    TextEditingController controller,
    String hint,
    IconData icon, [
    TextInputType type = TextInputType.text,
  ]) {
    return Container(
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _dividerColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _dividerColor.withValues(alpha: 0.4),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: type,
        style: GoogleFonts.manrope(
          color: _textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.manrope(color: _textMuted, fontSize: 13),
          prefixIcon: Icon(icon, color: _accentBlue, size: 20),
          filled: true,
          fillColor: _cardSurface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _accentBlue, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  // ─── Doctor Dropdown ─────────────────────────────────────────────
  Widget _docDropdown<T>({
    required T? value,
    required List<T> items,
    required String hint,
    required IconData icon,
    required void Function(T?) onChanged,
    String? Function(T?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _dividerColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _dividerColor.withValues(alpha: 0.4),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: DropdownButtonFormField<T>(
        initialValue: value,
        dropdownColor: _cardSurface,
        style: GoogleFonts.manrope(
          color: _textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        items: items
            .map((e) => DropdownMenuItem(value: e, child: Text(e.toString())))
            .toList(),
        onChanged: onChanged,
        validator: validator,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.manrope(color: _textMuted, fontSize: 13),
          prefixIcon: Icon(icon, color: _accentBlue, size: 20),
          filled: true,
          fillColor: _cardSurface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _accentBlue, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  // ─── Doctor Form ─────────────────────────────────────────────────
  Widget _buildDoctorForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _docSectionHeader(
          'Credentials',
          Icons.workspace_premium_rounded,
          _primaryBlue,
        ),
        const SizedBox(height: 12),
        _docField(
          _degreeController,
          'Degree (e.g. MBBS, MD)',
          Icons.school_rounded,
        ),
        const SizedBox(height: 12),
        _docDropdown<String>(
          value: _selectedSpecialization,
          items: AppConstants.specializations,
          hint: 'Select Specialization',
          icon: Icons.psychology_rounded,
          onChanged: (v) => setState(() {
            _selectedSpecialization = v;
            _specializationController.text = v ?? '';
          }),
          validator: (v) => v == null ? 'Required' : null,
        ),
        const SizedBox(height: 12),
        _docField(
          _experienceController,
          'Years of Experience',
          Icons.work_history_rounded,
          TextInputType.number,
        ),
        const SizedBox(height: 12),
        _docField(
          _licenseNoController,
          'Medical License No',
          Icons.verified_user_rounded,
        ),
        const SizedBox(height: 12),
        _docField(
          _hospitalsController,
          'Affiliated Hospitals (comma-separated)',
          Icons.local_hospital_rounded,
        ),

        const SizedBox(height: 24),
        _docSectionHeader(
          'Consultation Types',
          Icons.medical_information_rounded,
          _successGreen,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ['OPD', 'Emergency', 'Tele'].map((type) {
            final isSelected = _selectedConsultationTypes.contains(type);
            return GestureDetector(
              onTap: () => setState(() {
                isSelected
                    ? _selectedConsultationTypes.remove(type)
                    : _selectedConsultationTypes.add(type);
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? _successGreen.withValues(alpha: 0.12)
                      : _cardSurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? _successGreen : _dividerColor,
                    width: isSelected ? 2 : 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _dividerColor.withValues(alpha: 0.3),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isSelected) ...[
                      Icon(
                        Icons.check_circle_rounded,
                        color: _successGreen,
                        size: 14,
                      ),
                      const SizedBox(width: 5),
                    ],
                    Text(
                      type,
                      style: GoogleFonts.manrope(
                        color: isSelected ? _successGreen : _textMuted,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ─── Patient Form (Lavender Theme) ───────────────────────────────
  Widget _buildPatientForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Personal Details ──
        _patSectionHeader('Personal Details', Icons.person_rounded),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _patField(
                _dobController,
                'Date of Birth',
                Icons.calendar_today_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _patDropdown<String>(
                value: _selectedGender,
                items: const ['Male', 'Female', 'Other'],
                hint: 'Gender',
                icon: Icons.wc_rounded,
                onChanged: (v) => setState(() => _selectedGender = v!),
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),

        // ── Location ──
        _patSectionHeader('Location', Icons.location_on_rounded),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _patField(
                _cityController,
                'City',
                Icons.location_city_rounded,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _patField(_stateController, 'State', Icons.map_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _patField(
          _pincodeController,
          'Pincode',
          Icons.pin_drop_rounded,
          TextInputType.number,
        ),
        const SizedBox(height: 28),

        // ── Medical History ──
        _patSectionHeader('Medical History', Icons.health_and_safety_rounded),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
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
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedConditions.remove(cond);
                      } else {
                        if (cond == 'None') {
                          _selectedConditions.clear();
                        } else {
                          _selectedConditions.remove('None');
                        }
                        _selectedConditions.add(cond);
                      }
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? _lavenderPale : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? _lavenderDeep : _pCardBorder,
                        width: isSelected ? 1.5 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _lavenderDeep.withValues(alpha: 0.06),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isSelected) ...[
                          Icon(
                            Icons.check_circle_rounded,
                            color: _lavenderDeep,
                            size: 14,
                          ),
                          const SizedBox(width: 5),
                        ],
                        Text(
                          cond,
                          style: GoogleFonts.manrope(
                            color: isSelected ? _lavenderDeep : _pTextTertiary,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
        ),
        const SizedBox(height: 28),

        // ── Emergency Contact ──
        _patSectionHeader('Emergency Contact', Icons.emergency_rounded),
        const SizedBox(height: 12),
        _patField(
          _emergencyNameController,
          'Contact Name',
          Icons.person_rounded,
        ),
        const SizedBox(height: 12),
        _patField(
          _emergencyRelationController,
          'Relation',
          Icons.family_restroom_rounded,
          TextInputType.text,
          false,
        ),
        const SizedBox(height: 12),
        _patField(
          _emergencyPhoneController,
          'Contact Phone',
          Icons.phone_rounded,
          TextInputType.phone,
        ),
        const SizedBox(height: 20),


      ],
    );
  }

  // ─── Patient Section Header ───────────────────────────────────────
  Widget _patSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 22,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF5B3FA0), Color(0xFF8A72CC)],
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
            color: _lavenderDeep.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: _lavenderDeep, size: 15),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: GoogleFonts.manrope(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: _pTextPrimary,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  // ─── Patient Input Field ──────────────────────────────────────────
  Widget _patField(
    TextEditingController controller,
    String hint,
    IconData icon, [
    TextInputType type = TextInputType.text,
    bool required = true,
  ]) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _pCardBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: _lavenderDeep.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: _lavenderDeep.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: type,
        style: GoogleFonts.manrope(
          color: _pTextPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        validator: required
            ? (v) => (v == null || v.isEmpty) ? 'Required' : null
            : null,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.manrope(color: _pTextTertiary, fontSize: 13),
          prefixIcon: Icon(icon, color: _lavenderDeep, size: 20),
          filled: true,
          fillColor: Colors.white,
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
            borderSide: const BorderSide(color: _lavenderDeep, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.red),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.red),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  // ─── Patient Dropdown ─────────────────────────────────────────────
  Widget _patDropdown<T>({
    required T? value,
    required List<T> items,
    required String hint,
    required IconData icon,
    required void Function(T?) onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _pCardBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: _lavenderDeep.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: DropdownButtonFormField<T>(
        initialValue: value,
        dropdownColor: Colors.white,
        style: GoogleFonts.manrope(
          color: _pTextPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        items: items
            .map((e) => DropdownMenuItem(value: e, child: Text(e.toString())))
            .toList(),
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.manrope(color: _pTextTertiary, fontSize: 13),
          prefixIcon: Icon(icon, color: _lavenderDeep, size: 20),
          filled: true,
          fillColor: Colors.white,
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
            borderSide: const BorderSide(color: _lavenderDeep, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildHospitalForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Registration & Type ──
        _hospSectionHeader('Registration', Icons.numbers_rounded, _tealPrimary),
        const SizedBox(height: 12),
        _hospField(_regNoController, 'Registration No', Icons.numbers_rounded),
        const SizedBox(height: 12),
        _hospDropdown<String>(
          value: _selectedHospitalType,
          items: ['Government', 'Private', 'Clinic'],
          hint: 'Hospital Type',
          icon: Icons.business_rounded,
          onChanged: (v) => setState(() => _selectedHospitalType = v!),
        ),

        const SizedBox(height: 28),

        // ── Contact & Location ──
        _hospSectionHeader(
          'Contact & Location',
          Icons.location_on_rounded,
          _tealDark,
        ),
        const SizedBox(height: 12),
        _hospField(
          _fullAddressController,
          'Full Address',
          Icons.location_on_rounded,
        ),
        const SizedBox(height: 12),
        _hospField(
          _phoneController,
          'Phone Number',
          Icons.phone_rounded,
          TextInputType.phone,
        ),
        const SizedBox(height: 12),
        _hospField(
          _websiteController,
          'Website URL',
          Icons.language_rounded,
          TextInputType.url,
          false,
        ),

        const SizedBox(height: 28),

        // ── Admin Details ──
        _hospSectionHeader(
          'Admin Operator',
          Icons.admin_panel_settings_rounded,
          _tealPrimary,
        ),
        const SizedBox(height: 12),
        _hospField(_adminNameController, 'Admin Name', Icons.person_rounded),
        const SizedBox(height: 12),
        _hospField(
          _adminDesignationController,
          'Designation',
          Icons.badge_rounded,
          TextInputType.text,
          false,
        ),
        const SizedBox(height: 12),
        _hospField(
          _adminPhoneController,
          'Admin Phone',
          Icons.phone_android_rounded,
          TextInputType.phone,
        ),

        const SizedBox(height: 28),

        // ── Capacity ──
        _hospSectionHeader('Capacity', Icons.king_bed_rounded, _tealDark),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _hospField(
                _bedsController,
                'Total Beds',
                Icons.king_bed_rounded,
                TextInputType.number,
                false,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _hospField(
                _doctorsCountController,
                'No. of Doctors',
                Icons.medical_services_rounded,
                TextInputType.number,
                false,
              ),
            ),
          ],
        ),

        const SizedBox(height: 28),

        // ── Facilities ──
        _hospSectionHeader(
          'Facilities',
          Icons.local_hospital_rounded,
          _tealLight,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              [
                'OPD',
                'Emergency',
                'ICU',
                'Lab',
                'Pharmacy',
                'Blood Bank',
                'Radiology',
                'Physiotherapy',
              ].map((fac) {
                final isSelected = _selectedFacilities.contains(fac);
                return GestureDetector(
                  onTap: () => setState(() {
                    isSelected
                        ? _selectedFacilities.remove(fac)
                        : _selectedFacilities.add(fac);
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? _tealPrimary.withValues(alpha: 0.1)
                          : _hCardWhite,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? _tealPrimary : _hBorderLight,
                        width: isSelected ? 1.5 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _hShadow,
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isSelected) ...[
                          Icon(
                            Icons.check_circle_rounded,
                            color: _tealPrimary,
                            size: 14,
                          ),
                          const SizedBox(width: 5),
                        ],
                        Text(
                          fac,
                          style: GoogleFonts.manrope(
                            color: isSelected ? _tealPrimary : _hTextMuted,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
        ),
      ],
    );
  }

  // ─── Default (non-doctor) field ──────────────────────────────────
  Widget _buildField(
    TextEditingController controller,
    String hint,
    IconData icon, [
    TextInputType type = TextInputType.text,
  ]) {
    return TextFormField(
      controller: controller,
      keyboardType: type,
      validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: Colors.white54),
      ),
    );
  }
}
