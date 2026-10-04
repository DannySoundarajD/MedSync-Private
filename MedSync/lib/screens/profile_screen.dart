import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart' as local_auth;
import '../models/user_model.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';
import 'edit_profile_screen.dart';

import 'package:google_fonts/google_fonts.dart';
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  // ── Doctor Clinical Palette ──────────────────────────────────────
  static const Color _primaryBlue = Color(0xFF1565C0);
  static const Color _accentBlue = Color(0xFF1976D2);
  static const Color _deepSurface = Color(0xFFF0F6FF);
  static const Color _cardSurface = Color(0xFFFFFFFF);
  static const Color _textPrimary = Color(0xFF0D2137);
  static const Color _textMuted = Color(0xFF3D5A73);
  static const Color _successGreen = Color(0xFF2E7D32);
  static const Color _dividerColor = Color(0xFFBBD6F5);
  static const Color _emergencyRed = Color(0xFFC62828);

  // ── Hospital Teal Palette (mirrors HospitalDashboardScreen) ──────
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
  static const Color _hShadowColor = Color(0x0D004D40);

  // ── Patient Lavender Palette (mirrors PatientDashboardScreen) ────
  static const Color _lavenderDeep = Color(0xFF5B3FA0);
  static const Color _lavenderLight = Color(0xFFC4B8E3);
  static const Color _lavenderPale = Color(0xFFEDE8F7);
  static const Color _lavenderBg = Color(0xFFF3F0FA);
  static const Color _pTextPrimary = Color(0xFF1E1640);
  static const Color _pTextTertiary = Color(0xFF8D80AC);
  static const Color _pCardBorder = Color(0xFFDDD5F0);
  static const Color _pSuccessGreen = Color(0xFF2EA66A);
  static const Color _pErrorRed = Color(0xFFC44D4D);

  @override
  Widget build(BuildContext context) {
    return Consumer<local_auth.AuthProvider>(
      builder: (context, auth, child) {
        final user = auth.currentUser;

        if (auth.isLoading || user == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final isDoctor = user.role == UserRole.doctor;
        final isHospital = user.role == UserRole.hospital;
        final isPatient = user.role == UserRole.patient;

        if (isDoctor) {
          return _buildDoctorProfileScaffold(context, auth, user);
        } else if (isHospital) {
          return _buildHospitalProfileScaffold(context, auth, user);
        } else if (isPatient) {
          return _buildPatientProfileScaffold(context, auth, user);
        } else {
          return _buildDefaultProfileScaffold(context, auth, user);
        }
      },
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  HOSPITAL PROFILE — Teal Healthcare Theme
  // ═══════════════════════════════════════════════════════════════

  Widget _buildHospitalProfileScaffold(
    BuildContext context,
    local_auth.AuthProvider auth,
    MedSyncUser user,
  ) {
    return Scaffold(
      backgroundColor: _hBgWhite,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
          children: [
            // ── Teal Gradient Header ──
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [_tealDeep, _tealPrimary, _tealLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x55004D40),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // Decorative circles
                  Positioned(
                    top: -40,
                    right: -30,
                    child: Container(
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.05),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 30,
                    right: 40,
                    child: Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.04),
                      ),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
                      child: Column(
                        children: [
                          // Top bar
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'My Profile',
                                  style: GoogleFonts.manrope(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                              _hospitalAppBarAction(
                                Icons.edit_rounded,
                                'Edit Profile',
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const EditProfileScreen(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 28),
                          // Avatar
                          Container(
                            width: 90,
                            height: 90,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.4),
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 16,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              user.name.isNotEmpty
                                  ? user.name[0].toUpperCase()
                                  : 'H',
                              style: GoogleFonts.manrope(
                                color: Colors.white,
                                fontSize: 38,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            user.name,
                            style: GoogleFonts.manrope(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          // Hospital badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.local_hospital_rounded,
                                  size: 13,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  user.hospitalType != null &&
                                          user.hospitalType!.isNotEmpty
                                      ? '${user.hospitalType} Hospital'
                                      : 'Hospital',
                                  style: GoogleFonts.manrope(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          // Quick info bar
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.12),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _hospitalQuickStat(
                                  Icons.numbers_rounded,
                                  'Reg No',
                                  user.regNo ?? 'N/A',
                                ),
                                Container(
                                  width: 1,
                                  height: 28,
                                  color: Colors.white.withValues(alpha: 0.15),
                                ),
                                _hospitalQuickStat(
                                  Icons.verified_rounded,
                                  'Status',
                                  user.status ?? 'Active',
                                ),
                                Container(
                                  width: 1,
                                  height: 28,
                                  color: Colors.white.withValues(alpha: 0.15),
                                ),
                                _hospitalQuickStat(
                                  Icons.business_rounded,
                                  'Type',
                                  user.hospitalType ?? 'General',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Body Sections ──
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),

                  // ── Contact & Identity ──
                  _hospitalSectionHeader(
                    'Contact & Identity',
                    Icons.badge_rounded,
                    _tealPrimary,
                  ),
                  const SizedBox(height: 12),
                  _hospitalInfoCard(
                    icon: Icons.mail_rounded,
                    label: 'Email',
                    value: user.email,
                    color: _tealPrimary,
                  ),
                  const SizedBox(height: 10),
                  _hospitalInfoCard(
                    icon: Icons.fingerprint_rounded,
                    label: 'Account ID',
                    value: user.uid.toUpperCase().substring(0, 10),
                    color: _tealPrimary,
                  ),
                  if (user.phone != null && user.phone!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _hospitalInfoCard(
                      icon: Icons.phone_rounded,
                      label: 'Phone',
                      value: user.phone!,
                      color: _tealPrimary,
                    ),
                  ],
                  if (user.website != null && user.website!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _hospitalInfoCard(
                      icon: Icons.language_rounded,
                      label: 'Website',
                      value: user.website!,
                      color: _tealPrimary,
                    ),
                  ],

                  const SizedBox(height: 28),

                  // ── Institutional Info ──
                  _hospitalSectionHeader(
                    'Institutional Info',
                    Icons.apartment_rounded,
                    _tealDark,
                  ),
                  const SizedBox(height: 12),
                  _hospitalInfoCard(
                    icon: Icons.numbers_rounded,
                    label: 'Registration No',
                    value: user.regNo ?? 'N/A',
                    color: _tealDark,
                  ),
                  const SizedBox(height: 10),
                  _hospitalInfoCard(
                    icon: Icons.business_rounded,
                    label: 'Hospital Type',
                    value: user.hospitalType ?? 'N/A',
                    color: _tealDark,
                  ),
                  if (user.address != null) ...[
                    const SizedBox(height: 10),
                    _hospitalInfoCard(
                      icon: Icons.location_on_rounded,
                      label: 'Address',
                      value:
                          [
                                user.address?['street'],
                                user.address?['city'],
                                user.address?['state'],
                              ]
                              .where(
                                (v) => v != null && v.toString().isNotEmpty,
                              )
                              .join(', '),
                      color: _tealDark,
                    ),
                  ],

                  const SizedBox(height: 28),

                  // ── Admin Details ──
                  if (user.adminInfo != null) ...[
                    _hospitalSectionHeader(
                      'Admin Details',
                      Icons.admin_panel_settings_rounded,
                      _tealPrimary,
                    ),
                    const SizedBox(height: 12),
                    _hospitalInfoCard(
                      icon: Icons.person_rounded,
                      label: 'Admin Name',
                      value: user.adminInfo!['name'] ?? 'N/A',
                      color: _tealPrimary,
                    ),
                    const SizedBox(height: 10),
                    _hospitalInfoCard(
                      icon: Icons.phone_android_rounded,
                      label: 'Admin Phone',
                      value: user.adminInfo!['phone'] ?? 'N/A',
                      color: _tealPrimary,
                    ),
                    const SizedBox(height: 28),
                  ],

                  // ── Facilities ──
                  _hospitalSectionHeader(
                    'Facilities',
                    Icons.local_hospital_rounded,
                    _tealLight,
                  ),
                  const SizedBox(height: 12),
                  if (user.facilities != null && user.facilities!.isNotEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: user.facilities!
                          .map((f) => _hospitalChip(f, _tealPrimary))
                          .toList(),
                    )
                  else
                    Text(
                      'No facilities listed.',
                      style: GoogleFonts.manrope(
                        color: _hTextMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                  const SizedBox(height: 48),

                  // ── Sign Out ──
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                          color: Color(0xFFC62828),
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () async {
                        await auth.signOut();
                        if (context.mounted) {
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(),
                            ),
                            (route) => false,
                          );
                        }
                      },
                      icon: const Icon(
                        Icons.logout_rounded,
                        color: Color(0xFFC62828),
                      ),
                      label: Text(
                        'SIGN OUT',
                        style: GoogleFonts.manrope(
                          color: Color(0xFFC62828),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 120),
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

  Widget _hospitalAppBarAction(
    IconData icon,
    String tooltip,
    VoidCallback onPressed,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.white, size: 20),
        tooltip: tooltip,
        onPressed: onPressed,
      ),
    );
  }

  Widget _hospitalQuickStat(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, color: Colors.white.withValues(alpha: 0.7), size: 16),
        const SizedBox(height: 6),
        Text(
          value,
          style: GoogleFonts.manrope(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.manrope(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _hospitalSectionHeader(String title, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 0),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 22,
            decoration: BoxDecoration(
              gradient: LinearGradient(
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
      ),
    );
  }

  Widget _hospitalInfoCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _hCardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _hBorderLight, width: 1),
        boxShadow: [
          BoxShadow(
            color: _hShadowColor,
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: color.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 17),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.manrope(
                    fontSize: 11,
                    color: _hTextMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _hTextPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _hospitalChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
      ),
      child: Text(
        label,
        style: GoogleFonts.manrope(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  DOCTOR PROFILE — Clinical Blue Theme
  // ═══════════════════════════════════════════════════════════════

  Widget _buildDoctorProfileScaffold(
    BuildContext context,
    local_auth.AuthProvider auth,
    MedSyncUser user,
  ) {
    return Scaffold(
      backgroundColor: _deepSurface,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          // ── Gradient AppBar / Hero ──
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF0D47A1),
                    Color(0xFF1565C0),
                    Color(0xFF1E88E5),
                  ],
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x441565C0),
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Column(
                    children: [
                      // top bar
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'My Profile',
                              style: GoogleFonts.manrope(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          _doctorAppBarAction(
                            Icons.edit_rounded,
                            'Edit Profile',
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const EditProfileScreen(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      // Avatar
                      Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.5),
                            width: 3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          user.name.isNotEmpty
                              ? user.name[0].toUpperCase()
                              : '?',
                          style: GoogleFonts.manrope(
                            color: Colors.white,
                            fontSize: 38,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        user.name,
                        style: GoogleFonts.manrope(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Doctor badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.medical_services_rounded,
                              size: 13,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              user.specialization != null &&
                                      user.specialization!.isNotEmpty
                                  ? 'Dr. • ${user.specialization}'
                                  : 'Doctor',
                              style: GoogleFonts.manrope(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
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
          ),

          // ── Body Content ──
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Essential Info ──
                _doctorSectionHeader(
                  'Contact & Identity',
                  Icons.badge_rounded,
                  _accentBlue,
                ),
                const SizedBox(height: 12),
                _doctorInfoCard(
                  icon: Icons.mail_rounded,
                  label: 'Email',
                  value: user.email,
                  color: _accentBlue,
                ),
                const SizedBox(height: 10),
                _doctorInfoCard(
                  icon: Icons.fingerprint_rounded,
                  label: 'Account ID',
                  value: user.uid.toUpperCase().substring(0, 10),
                  color: _accentBlue,
                ),
                if (user.phone != null && user.phone!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _doctorInfoCard(
                    icon: Icons.phone_rounded,
                    label: 'Phone',
                    value: user.phone!,
                    color: _accentBlue,
                  ),
                ],

                const SizedBox(height: 28),

                // ── Professional Info ──
                _doctorSectionHeader(
                  'Professional Info',
                  Icons.workspace_premium_rounded,
                  _primaryBlue,
                ),
                const SizedBox(height: 12),
                _doctorInfoCard(
                  icon: Icons.school_rounded,
                  label: 'Degree',
                  value: user.degree ?? 'Not provided',
                  color: _primaryBlue,
                ),
                const SizedBox(height: 10),
                _doctorInfoCard(
                  icon: Icons.psychology_rounded,
                  label: 'Specialization',
                  value: user.specialization ?? 'General',
                  color: _primaryBlue,
                ),
                const SizedBox(height: 10),
                _doctorInfoCard(
                  icon: Icons.work_history_rounded,
                  label: 'Experience',
                  value: '${user.experience ?? "0"} Years',
                  color: _primaryBlue,
                ),
                const SizedBox(height: 10),
                _doctorInfoCard(
                  icon: Icons.verified_user_rounded,
                  label: 'License No',
                  value: user.licenseNo ?? 'N/A',
                  color: _primaryBlue,
                ),

                const SizedBox(height: 28),

                // ── Consultation Types ──
                _doctorSectionHeader(
                  'Consultation Types',
                  Icons.medical_information_rounded,
                  _successGreen,
                ),
                const SizedBox(height: 12),
                if (user.consultationTypes != null &&
                    user.consultationTypes!.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: user.consultationTypes!
                        .map((t) => _doctorChip(t, _successGreen))
                        .toList(),
                  )
                else
                  _emptyHint('No consultation types specified'),

                const SizedBox(height: 48),

                // ── Sign Out ──
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: _emergencyRed, width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () async {
                      await auth.signOut();
                      if (context.mounted) {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                          (route) => false,
                        );
                      }
                    },
                    icon: const Icon(
                      Icons.logout_rounded,
                      color: _emergencyRed,
                    ),
                    label: Text(
                      'SIGN OUT',
                      style: GoogleFonts.manrope(
                        color: _emergencyRed,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 120),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _doctorAppBarAction(
    IconData icon,
    String tooltip,
    VoidCallback onPressed,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.white, size: 20),
        tooltip: tooltip,
        onPressed: onPressed,
      ),
    );
  }

  Widget _doctorSectionHeader(String title, IconData icon, Color color) {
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

  Widget _doctorInfoCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: color, size: 17),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.manrope(
                    fontSize: 11,
                    color: _textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _doctorChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
      ),
      child: Text(
        label,
        style: GoogleFonts.manrope(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _emptyHint(String msg) {
    return Text(msg, style: GoogleFonts.manrope(color: _textMuted, fontSize: 13));
  }

  // ═══════════════════════════════════════════════════════════════
  //  PATIENT PROFILE — Lavender Theme (mirrors PatientDashboard)
  // ═══════════════════════════════════════════════════════════════

  Widget _buildPatientProfileScaffold(
    BuildContext context,
    local_auth.AuthProvider auth,
    MedSyncUser user,
  ) {
    return Scaffold(
      backgroundColor: _lavenderBg,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // ── Lavender Gradient Header ──
            Container(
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
                    color: Color(0xFF4A2E8F).withValues(alpha: 0.4),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // Decorative circles
                  Positioned(
                    top: -40,
                    right: -30,
                    child: Container(
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.05),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 30,
                    right: 40,
                    child: Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.04),
                      ),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                      child: Column(
                        children: [
                          // Top bar
                          Row(
                            children: [
                              // Logo / Brand
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.1),
                                    width: 1,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.local_hospital_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'My Profile',
                                  style: GoogleFonts.manrope(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                              // Edit button
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.edit_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  tooltip: 'Edit Profile',
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const EditProfileScreen(),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 24),
                          // Avatar
                          Container(
                            width: 90,
                            height: 90,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.4),
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 16,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              user.name.isNotEmpty
                                  ? user.name[0].toUpperCase()
                                  : 'P',
                              style: GoogleFonts.manrope(
                                color: Colors.white,
                                fontSize: 38,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          SizedBox(height: 14),
                          Text(
                            user.name,
                            style: GoogleFonts.manrope(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: 8),
                          // Patient badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _pSuccessGreen,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: _pSuccessGreen.withValues(alpha: 0.4),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.white.withValues(
                                          alpha: 0.6,
                                        ),
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(width: 7),
                                Text(
                                  'Active Patient',
                                  style: GoogleFonts.manrope(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          // Quick info bar
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.12),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _patientQuickStat(
                                  Icons.mail_rounded,
                                  'Email',
                                  user.email.length > 14
                                      ? '${user.email.substring(0, 13)}…'
                                      : user.email,
                                ),
                                Container(
                                  width: 1,
                                  height: 28,
                                  color: Colors.white.withValues(alpha: 0.15),
                                ),
                                _patientQuickStat(
                                  Icons.cake_rounded,
                                  'DOB',
                                  user.dob ?? 'N/A',
                                ),
                                Container(
                                  width: 1,
                                  height: 28,
                                  color: Colors.white.withValues(alpha: 0.15),
                                ),
                                _patientQuickStat(
                                  Icons.wc_rounded,
                                  'Gender',
                                  user.gender ?? 'N/A',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Body ──
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_lavenderPale, _lavenderBg, Colors.white],
                  stops: [0.0, 0.35, 1.0],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: 8),

                    // ── Contact & Identity ──
                    _patientSectionHeader(
                      'Contact & Identity',
                      Icons.badge_rounded,
                    ),
                    const SizedBox(height: 12),
                    _patientInfoCard(
                      icon: Icons.mail_rounded,
                      label: 'Email',
                      value: user.email,
                    ),
                    const SizedBox(height: 10),
                    _patientInfoCard(
                      icon: Icons.fingerprint_rounded,
                      label: 'Account ID',
                      value: user.uid.toUpperCase().substring(0, 10),
                    ),
                    if (user.phone != null && user.phone!.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _patientInfoCard(
                        icon: Icons.phone_rounded,
                        label: 'Phone',
                        value: user.phone!,
                      ),
                    ],

                    const SizedBox(height: 28),

                    // ── Medical Profile ──
                    _patientSectionHeader(
                      'Medical Profile',
                      Icons.medical_information_rounded,
                    ),
                    const SizedBox(height: 12),
                    _patientInfoCard(
                      icon: Icons.cake_rounded,
                      label: 'Date of Birth',
                      value: user.dob ?? 'Not provided',
                    ),
                    const SizedBox(height: 10),
                    _patientInfoCard(
                      icon: Icons.wc_rounded,
                      label: 'Gender',
                      value: user.gender ?? 'Not provided',
                    ),
                    if (user.address != null) ...[
                      const SizedBox(height: 10),
                      _patientInfoCard(
                        icon: Icons.location_on_rounded,
                        label: 'Location',
                        value:
                            [
                                  user.address?['city'],
                                  user.address?['state'],
                                  user.address?['pincode'],
                                ]
                                .where(
                                  (v) => v != null && v.toString().isNotEmpty,
                                )
                                .join(', '),
                      ),
                    ],

                    const SizedBox(height: 28),

                    // ── Medical Background ──
                    _patientSectionHeader(
                      'Medical Background',
                      Icons.health_and_safety_rounded,
                    ),
                    const SizedBox(height: 12),
                    if (user.conditions == null ||
                        user.conditions!.isEmpty ||
                        user.conditions!.contains('None'))
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _pCardBorder, width: 1),
                          boxShadow: [
                            BoxShadow(
                              color: _lavenderDeep.withValues(alpha: 0.06),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle_outline_rounded,
                              color: Color(0xFF2EA66A),
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'No existing medical conditions reported.',
                              style: GoogleFonts.manrope(
                                color: Color(0xFF4A3D6E),
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: user.conditions!
                            .map((c) => _patientChip(c))
                            .toList(),
                      ),

                    SizedBox(height: 28),

                    // ── Emergency Contact ──
                    _patientSectionHeader(
                      'Emergency Contact',
                      Icons.emergency_rounded,
                    ),
                    const SizedBox(height: 12),
                    if (user.emergencyContact != null) ...[
                      _patientInfoCard(
                        icon: Icons.person_rounded,
                        label: 'Name',
                        value: user.emergencyContact!['name'] ?? 'N/A',
                      ),
                      const SizedBox(height: 10),
                      _patientInfoCard(
                        icon: Icons.family_restroom_rounded,
                        label: 'Relation',
                        value: user.emergencyContact!['relation'] ?? 'N/A',
                      ),
                      const SizedBox(height: 10),
                      _patientInfoCard(
                        icon: Icons.phone_rounded,
                        label: 'Phone',
                        value: user.emergencyContact!['phone'] ?? 'N/A',
                      ),
                    ] else
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _pCardBorder, width: 1),
                          boxShadow: [
                            BoxShadow(
                              color: _lavenderDeep.withValues(alpha: 0.06),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              color: Color(0xFF8D80AC),
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'No emergency contact set.',
                              style: GoogleFonts.manrope(
                                color: Color(0xFF4A3D6E),
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),

                    SizedBox(height: 48),

                    // ── Sign Out ──
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: _pErrorRed, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () async {
                          await auth.signOut();
                          if (context.mounted) {
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LoginScreen(),
                              ),
                              (route) => false,
                            );
                          }
                        },
                        icon: const Icon(
                          Icons.logout_rounded,
                          color: _pErrorRed,
                        ),
                        label: Text(
                          'SIGN OUT',
                          style: GoogleFonts.manrope(
                            color: _pErrorRed,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 110),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _patientQuickStat(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, color: Colors.white.withValues(alpha: 0.7), size: 16),
        SizedBox(height: 6),
        Text(
          value,
          style: GoogleFonts.manrope(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.manrope(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _patientSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 0),
      child: Row(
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
          SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: _lavenderDeep.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: _lavenderDeep, size: 15),
          ),
          SizedBox(width: 10),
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
      ),
    );
  }

  Widget _patientInfoCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _pCardBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: _lavenderDeep.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: _lavenderDeep.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _lavenderPale,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: _lavenderDeep, size: 17),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.manrope(
                    fontSize: 11,
                    color: _pTextTertiary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  value,
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _pTextPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _patientChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: _lavenderPale,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _lavenderLight, width: 1.5),
      ),
      child: Text(
        label,
        style: GoogleFonts.manrope(
          color: _lavenderDeep,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  NON-DOCTOR PROFILE — Original Dark Theme (unchanged)
  // ═══════════════════════════════════════════════════════════════

  Widget _buildDefaultProfileScaffold(
    BuildContext context,
    local_auth.AuthProvider auth,
    MedSyncUser user,
  ) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppTheme.primaryColor.withAlpha((255 * 0.3).toInt()),
              AppTheme.backgroundColor,
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: IconButton(
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: Colors.white70,
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EditProfileScreen(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                _buildAvatar(user),
                const SizedBox(height: 16),
                Text(
                  user.name,
                  style: GoogleFonts.manrope(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                _buildRoleBadge(user.role),
                const SizedBox(height: 40),
                _buildInfoCard(
                  icon: Icons.mail_outline,
                  label: 'Email',
                  value: user.email,
                ),
                const SizedBox(height: 12),
                _buildInfoCard(
                  icon: Icons.badge_outlined,
                  label: 'Account ID',
                  value: user.uid.toUpperCase().substring(0, 10),
                ),
                if (user.phone != null && user.phone!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _buildInfoCard(
                    icon: Icons.phone_android_outlined,
                    label: 'Phone',
                    value: user.phone!,
                  ),
                ],
                const SizedBox(height: 32),
                if (user.role == UserRole.patient) _buildPatientDetails(user),
                if (user.role == UserRole.hospital) _buildHospitalDetails(user),
                const SizedBox(height: 48),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.withAlpha(200),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: () async {
                      await auth.signOut();
                      if (context.mounted) {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                          (route) => false,
                        );
                      }
                    },
                    icon: const Icon(Icons.logout_rounded),
                    label: Text(
                      'SIGN OUT',
                      style: GoogleFonts.manrope(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(MedSyncUser user) {
    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withAlpha((255 * 0.5).toInt()),
            blurRadius: 24,
            spreadRadius: 4,
          ),
        ],
      ),
      child: Center(
        child: Text(
          user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
          style: GoogleFonts.manrope(
            color: Colors.white,
            fontSize: 42,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildRoleBadge(UserRole role) {
    String label;
    IconData icon;
    Color color;
    switch (role) {
      case UserRole.hospital:
        label = 'Hospital';
        icon = Icons.local_hospital_outlined;
        color = Colors.orangeAccent;
        break;
      default:
        label = 'Patient';
        icon = Icons.person_outline;
        color = AppTheme.primaryColor;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha((255 * 0.1).toInt()),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withAlpha((255 * 0.5).toInt()),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.manrope(
              fontWeight: FontWeight.bold,
              color: color,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPatientDetails(MedSyncUser user) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Medical Profile'),
        _buildInfoCard(
          icon: Icons.cake_outlined,
          label: 'DOB / Age',
          value: user.dob ?? 'Not provided',
        ),
        const SizedBox(height: 12),
        _buildInfoCard(
          icon: Icons.person_search_outlined,
          label: 'Gender',
          value: user.gender ?? 'Not provided',
        ),
        const SizedBox(height: 24),
        _sectionHeader('Medical Background'),
        if (user.conditions == null ||
            user.conditions!.isEmpty ||
            user.conditions!.contains('None'))
          Text(
            'No existing medical conditions reported.',
            style: GoogleFonts.manrope(color: Colors.white60, fontSize: 13),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: user.conditions!.map((c) => _buildChip(c)).toList(),
          ),
        const SizedBox(height: 24),
        _sectionHeader('Emergency Contact'),
        if (user.emergencyContact != null) ...[
          _buildInfoCard(
            icon: Icons.person_outline,
            label: 'Name',
            value: user.emergencyContact!['name'] ?? 'N/A',
          ),
          const SizedBox(height: 12),
          _buildInfoCard(
            icon: Icons.family_restroom_outlined,
            label: 'Relation',
            value: user.emergencyContact!['relation'] ?? 'N/A',
          ),
          const SizedBox(height: 12),
          _buildInfoCard(
            icon: Icons.phone_outlined,
            label: 'Phone',
            value: user.emergencyContact!['phone'] ?? 'N/A',
          ),
        ] else
          Text(
            'No emergency contact set.',
            style: GoogleFonts.manrope(color: Colors.white60, fontSize: 13),
          ),
      ],
    );
  }

  Widget _buildHospitalDetails(MedSyncUser user) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Institutional Info'),
        _buildInfoCard(
          icon: Icons.numbers_outlined,
          label: 'Reg No',
          value: user.regNo ?? 'N/A',
        ),
        const SizedBox(height: 12),
        _buildInfoCard(
          icon: Icons.business_outlined,
          label: 'Type',
          value: user.hospitalType ?? 'N/A',
        ),
        if (user.website != null) ...[
          const SizedBox(height: 12),
          _buildInfoCard(
            icon: Icons.language_outlined,
            label: 'Website',
            value: user.website!,
          ),
        ],
        const SizedBox(height: 24),
        _sectionHeader('Admin Details'),
        if (user.adminInfo != null) ...[
          _buildInfoCard(
            icon: Icons.admin_panel_settings_outlined,
            label: 'Admin',
            value: user.adminInfo!['name'] ?? 'N/A',
          ),
          const SizedBox(height: 12),
          _buildInfoCard(
            icon: Icons.phone_android_outlined,
            label: 'Admin Phone',
            value: user.adminInfo!['phone'] ?? 'N/A',
          ),
        ],
        const SizedBox(height: 24),
        _sectionHeader('Facilities'),
        if (user.facilities != null)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: user.facilities!.map((f) => _buildChip(f)).toList(),
          )
        else
          Text(
            'No facilities listed.',
            style: GoogleFonts.manrope(color: Colors.white60),
          ),
      ],
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: GoogleFonts.manrope(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: AppTheme.primaryColor.withAlpha(200),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(20),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withAlpha(30)),
      ),
      child: Text(
        label,
        style: GoogleFonts.manrope(color: Colors.white70, fontSize: 12),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.glassBox(opacity: 0.05),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryColor.withAlpha(180), size: 20),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.manrope(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.5),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.manrope(
                    fontSize: 15,
                    fontWeight: FontWeight.normal,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}




