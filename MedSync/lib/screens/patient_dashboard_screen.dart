import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'sos_map_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import '../providers/auth_provider.dart' as local_auth;
import 'registration_screen.dart';
import 'token_confirmation_screen.dart';
import 'chat_screen.dart';
import 'slot_booking_screen.dart';
import 'medical_passport_screen.dart';
import '../services/pdf_service.dart';
import '../models/patient_model.dart';

class PatientDashboardScreen extends StatelessWidget {
  const PatientDashboardScreen({
    super.key,
    this.onNavigateToProfile,
    this.onNavigateToAppointments,
  });

  final VoidCallback? onNavigateToProfile;
  final VoidCallback? onNavigateToAppointments;

  Widget _buildAvailableSlotsRow(BuildContext context) {
    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection('slots')
          .where('assignmentStatus', isEqualTo: 'approved')
          .where('isAvailable', isEqualTo: true)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            height: 160,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 3,
              padding: const EdgeInsets.only(right: 20),
              itemBuilder: (context, index) {
                return Shimmer.fromColors(
                  baseColor: _lavenderPale,
                  highlightColor: _white,
                  child: Container(
                    width: 190,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: BoxDecoration(
                      color: _white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                );
              },
            ),
          );
        }

        final now = DateTime.now();
        final docs =
            snapshot.data?.docs.where((doc) {
              try {
                final data = doc.data() as Map<String, dynamic>;
                final String endStr = data['endTime'] ?? data['dateTime'];
                final dt = DateTime.parse(endStr);
                return dt.isAfter(now);
              } catch (e) {
                return false;
              }
            }).toList() ??
            [];

        // Optionally limit to top 10 after filtering
        if (docs.length > 10) docs.length = 10;

        if (docs.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: _softCard(),
            child: Text(
              'No slots available at the moment.',
              style: GoogleFonts.manrope(color: _textTertiary, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          );
        }

        return SizedBox(
          height: 160,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: docs.length,
            padding: const EdgeInsets.only(right: 20),
            itemBuilder: (context, index) {
              final slot = docs[index].data() as Map<String, dynamic>;
              final dt = DateTime.parse(slot['dateTime']);

              return Container(
                width: 190,
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.all(16),
                decoration: _softCard(
                  borderColor: _lavenderLight.withValues(alpha: 0.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dr. ${slot['doctorName'] ?? 'Doctor'}',
                      style: GoogleFonts.manrope(
                        color: _textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      slot['doctorSpecialization'] ?? 'Specialist',
                      style: GoogleFonts.manrope(
                        color: _textTertiary,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time,
                          size: 13,
                          color: _lavenderDeep,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            DateFormat('MMM d, h:mm a').format(dt),
                            style: GoogleFonts.manrope(
                              color: _lavenderDeep,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SlotBookingScreen(
                              doctor: {
                                'uid': slot['doctorId'],
                                'name': slot['doctorName'],
                                'specialization': slot['doctorSpecialization'],
                              },
                              hospitalId: slot['hospitalId'],
                              initialDate: dt,
                            ),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: _lavenderDeep.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Book Now',
                          style: GoogleFonts.manrope(
                            color: _lavenderDeep,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  String _ensureString(dynamic value) {
    if (value == null) return '';
    if (value is String) return value;
    if (value is List) return value.join(', ');
    return value.toString();
  }

  // Patient Lavender Palette (matches PatientProfileScreen)
  static const Color _lavenderDeep = Color(0xFF5B3FA0);
  static const Color _lavenderMid = Color(0xFF7355B8);
  static const Color _lavenderLight = Color(0xFFC4B8E3);
  static const Color _lavenderPale = Color(0xFFEDE8F7);
  static const Color _lavenderBg = Color(0xFFF3F0FA);
  static const Color _white = Colors.white;
  static const Color _textPrimary = Color(0xFF1E1640);
  static const Color _textSecondary = Color(0xFF4A3D6E);
  static const Color _textTertiary = Color(0xFF8D80AC);
  static const Color _cardBorder = Color(0xFFDDD5F0);
  static const Color _successGreen = Color(0xFF2EA66A);
  static const Color _warningAmber = Color(0xFFE08A18);
  static const Color _infoBlue = Color(0xFF4A7FCC);
  static const Color _errorRed = Color(0xFFC44D4D);

  BoxDecoration _softCard({Color? borderColor}) => BoxDecoration(
    color: _white,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: borderColor ?? _cardBorder, width: 1),
    boxShadow: [
      BoxShadow(
        color: _lavenderDeep.withValues(alpha: 0.08),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<local_auth.AuthProvider>(context);
    final user = auth.currentUser;

    return Scaffold(
      backgroundColor: _lavenderBg,
      body: Column(
        children: [
          // ── Static Header ───────────────────────────────────────
          _buildStickyHeader(context, user),

          // ── Scrollable Body ─────────────────────────────────────
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_lavenderPale, _lavenderBg, _white],
                  stops: [0.0, 0.35, 1.0],
                ),
              ),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 900),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // ── Book Appointment Card ────────────────────
                                _buildActionCard(
                                  context,
                                  title: 'Book Appointment',
                                  subtitle: 'AI-driven specialist matching',
                                  icon: Icons.event_note_rounded,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const RegistrationScreen(),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                // ── Medical Passport Card ────────────────────
                                _buildActionCard(
                                  context,
                                  title: 'Medical Passport',
                                  subtitle: 'Share your verified health summary',
                                  icon: Icons.assignment_ind_rounded,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const MedicalPassportScreen(),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 28),

                                // ── Active Token (Real-time) ──────────────────
                                if (user != null)
                                  StreamBuilder<DocumentSnapshot>(
                                    stream: FirebaseFirestore.instance
                                        .collection('patients')
                                        .doc(user.uid)
                                        .snapshots(),
                                    builder: (context, snapshot) {
                                      if (snapshot.hasData && snapshot.data!.exists) {
                                        final data = snapshot.data!.data() as Map<String, dynamic>;
                                        final tokenId = data['tokenId'] as String?;
                                        if (tokenId != null && tokenId.isNotEmpty) {
                                          final tempPatient = PatientDetails.fromJson(data);
                                          // Removed WidgetsBinding callback to prevent infinite rebuilds
                                          return Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              _buildSectionTitle('Active Token'),
                                              const SizedBox(height: 12),
                                              _buildTokenCard(context, tempPatient),
                                              const SizedBox(height: 28),
                                            ],
                                          );
                                        }
                                      }
                                      return const SizedBox.shrink();
                                    },
                                  ),

                                // ── Available Slots ─────────────────────────────
                                _buildSectionTitle('Available Slots'),
                                const SizedBox(height: 12),
                                _buildAvailableSlotsRow(context),
                                const SizedBox(height: 28),

                                // ── Appointments ─────────────────────────────
                                _buildSectionTitle(
                                  'Your Appointments',
                                  onSeeAll: onNavigateToAppointments,
                                ),
                                const SizedBox(height: 8),
                                _buildAppointmentsList(context, user),
                                const SizedBox(height: 32),
                              ],
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── STICKY HEADER ─────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildStickyHeader(BuildContext context, dynamic user) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      padding: EdgeInsets.only(
        top: topPadding + 12,
        bottom: 18,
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
            color: Color(0xFF4A2E8F).withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── Top row: logo + notification ─────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Logo / Brand
              Row(
                children: [
                  Container(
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
                      Icons.local_hospital_rounded,
                      color: _white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MedSync',
                        style: GoogleFonts.manrope(
                          color: _white,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      Text(
                        'Patient Portal',
                        style: GoogleFonts.manrope(
                          color: _white.withValues(alpha: 0.65),
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // Notification + Avatar + SOS
              Row(
                children: [
                  InkWell(
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const SOSMapScreen()));
                    },
                    borderRadius: BorderRadius.circular(13),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: Colors.redAccent.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                      ),
                      child: const Center(
                        child: Text(
                          'SOS',
                          style: TextStyle(
                            color: Colors.redAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: _white.withValues(alpha: 0.08),
                        width: 1,
                      ),
                    ),
                    child: Stack(
                      children: [
                        const Center(
                          child: Icon(
                            Icons.notifications_outlined,
                            color: _white,
                            size: 22,
                          ),
                        ),
                        Positioned(
                          top: 9,
                          right: 10,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF6B6B),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Color(0xFF4A2E8F),
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  InkWell(
                    onTap: onNavigateToProfile,
                    borderRadius: BorderRadius.circular(13),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: _white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: _white.withValues(alpha: 0.2),
                          width: 1.5,
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.person_outline_rounded,
                          color: _white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 20),

          // ── Greeting row ────────────────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _white.withValues(alpha: 0.12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getGreeting(),
                  style: GoogleFonts.manrope(
                    color: _white.withValues(alpha: 0.7),
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user?.name ?? 'Welcome',
                  style: GoogleFonts.manrope(
                    color: _white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.redAccent.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.phone_in_talk_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Emergency Contact',
                              style: GoogleFonts.manrope(
                                color: _white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.3,
                              ),
                            ),
                            Text(
                              '(Foreign call required)',
                              style: GoogleFonts.manrope(
                                color: _white,
                                fontSize: 9,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '+13365301201',
                              style: GoogleFonts.manrope(
                                color: _white,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () async {
                            try {
                              await FlutterPhoneDirectCaller.callNumber('+13365301201');
                            } catch (e) {
                              // Show error message to user
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Could not make call: $e'),
                                    backgroundColor: Colors.redAccent,
                                  ),
                                );
                              }
                            }
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.call_rounded,
                                  color: _white,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Call',
                                  style: GoogleFonts.manrope(
                                    color: _white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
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
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Greeting helper ─────────────────────────────────────────────────
  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning 👋';
    if (hour < 17) return 'Good Afternoon 👋';
    return 'Good Evening 👋';
  }

  // ── Section Title ───────────────────────────────────────────────────
  Widget _buildSectionTitle(String title, {VoidCallback? onSeeAll}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                color: _lavenderDeep,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              title,
              style: GoogleFonts.manrope(
                color: _textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 17,
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
        if (onSeeAll != null)
          InkWell(
            onTap: onSeeAll,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'View All',
                    style: GoogleFonts.manrope(
                      color: _lavenderDeep,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 11,
                    color: _lavenderDeep,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ── Book Appointment Card ───────────────────────────────────────────
  Widget _buildActionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF5B3FA0), Color(0xFF7355B8), Color(0xFF8568C9)],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: _lavenderDeep.withValues(alpha: 0.35),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: _white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: _white, size: 28),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.manrope(
                        color: _white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: GoogleFonts.manrope(
                        color: _white.withValues(alpha: 0.7),
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  color: _white,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Token Card ──────────────────────────────────────────────────────
  Widget _buildTokenCard(BuildContext context, dynamic patient) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => TokenConfirmationScreen(patient: patient as PatientDetails),
          ),
        ),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: _softCard(borderColor: _lavenderLight),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _lavenderPale,
                  borderRadius: BorderRadius.circular(14),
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
                      patient.tokenId!,
                      style: GoogleFonts.manrope(
                        color: _textPrimary,
                        fontWeight: FontWeight.w700,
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
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: _lavenderPale,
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
    );
  }

  // ── Appointments Stream ─────────────────────────────────────────────
  Widget _buildAppointmentsList(BuildContext context, dynamic user) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('appointments')
          .where('patientId', isEqualTo: user?.uid)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: _softCard(
              borderColor: _errorRed.withValues(alpha: 0.3),
            ),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _errorRed.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: _errorRed,
                    size: 22,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Error loading appointments: ${snapshot.error}',
                  style: GoogleFonts.manrope(
                    color: _errorRed,
                    fontSize: 12,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return ListView.separated(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 2,
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              return Shimmer.fromColors(
                baseColor: _lavenderPale,
                highlightColor: _white,
                child: Container(
                  height: 120,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: _white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              );
            },
          );
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
            decoration: _softCard(),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: _lavenderPale,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.calendar_today_rounded,
                    color: _lavenderMid,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'No appointments yet',
                  style: GoogleFonts.manrope(
                    color: _textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Book your first appointment to get started',
                  style: GoogleFonts.manrope(color: _textTertiary, fontSize: 13),
                ),
              ],
            ),
          );
        }
        final displayDocs = docs.take(2).toList();
        return ListView.separated(
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: displayDocs.length,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (context, index) {
            final appt = displayDocs[index].data() as Map<String, dynamic>;
            return _buildAppointmentCard(context, appt);
          },
        );
      },
    );
  }

  // ── Appointment Card ────────────────────────────────────────────────
  Widget _buildAppointmentCard(
    BuildContext context,
    Map<String, dynamic> appt,
  ) {
    final String? timeStr = appt['time']?.toString();
    final DateTime time = timeStr != null && timeStr.isNotEmpty ? DateTime.parse(timeStr) : DateTime.now();
    final String? endTimeStr = appt['endTime']?.toString();
    final DateTime? endTime = endTimeStr != null && endTimeStr.isNotEmpty ? DateTime.parse(endTimeStr) : null;
    final auth = Provider.of<local_auth.AuthProvider>(context, listen: false);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _softCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Date block
                Container(
                  width: 54,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _lavenderPale,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _lavenderLight, width: 1),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat('MMM').format(time).toUpperCase(),
                        style: GoogleFonts.manrope(
                          color: _lavenderDeep,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormat('d').format(time),
                        style: GoogleFonts.manrope(
                          color: _textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dr. ${_ensureString(appt['doctorName']).isNotEmpty ? _ensureString(appt['doctorName']) : 'Doctor'}',
                        style: GoogleFonts.manrope(
                          color: _textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: _textTertiary,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              _ensureString(appt['hospitalName']).isNotEmpty ? _ensureString(appt['hospitalName']) : 'Unknown Hospital',
                              style: GoogleFonts.manrope(
                                color: _textTertiary,
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 13,
                            color: _lavenderDeep,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              endTime != null
                                  ? '${DateFormat('hh:mm a').format(time)} - ${DateFormat('hh:mm a').format(endTime)}'
                                  : DateFormat('hh:mm a').format(time),
                              style: GoogleFonts.manrope(
                                color: _lavenderDeep,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (appt['status'] == 'resolved_remote') ...[
            const SizedBox(height: 16),
            _buildPrescriptionSection(appt),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              // Chat button
              Expanded(
                child: Container(
                  height: 38,
                  decoration: BoxDecoration(
                    color: _lavenderPale,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _lavenderLight, width: 1),
                  ),
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChatScreen(
                            otherUserId: _ensureString(appt['doctorId']).isNotEmpty ? _ensureString(appt['doctorId']) : '',
                            otherUserName: _ensureString(appt['doctorName']).isNotEmpty ? _ensureString(appt['doctorName']) : 'Doctor',
                            myName: auth.currentUser?.name ?? 'Patient',
                          ),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.forum_outlined,
                          color: _lavenderDeep,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'CHAT',
                          style: GoogleFonts.manrope(
                            color: _lavenderDeep,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildStatusBadge(appt['status']),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Prescription Section ────────────────────────────────────────────
  Widget _buildPrescriptionSection(Map<String, dynamic> appt) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _lavenderPale.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _lavenderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.description_outlined,
                    color: _lavenderDeep,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Medical Prescription',
                    style: GoogleFonts.manrope(
                      color: _lavenderDeep,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _lavenderDeep.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _lavenderDeep.withValues(alpha: 0.15),
                    width: 1,
                  ),
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.file_download_outlined,
                    color: _lavenderDeep,
                    size: 16,
                  ),
                  onPressed: () =>
                      PdfService.generatePrescriptionPdf(appointmentData: appt),
                  padding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildDetailRow('Remedy', _ensureString(appt['ai_remedy'])),
          const SizedBox(height: 10),
          _buildDetailRow('Medicine', _ensureString(appt['ai_medicine'])),
          if (_ensureString(appt['doctor_opinion']).isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Divider(color: _lavenderLight, height: 1),
            ),
            _buildDetailRow(
              'Doctor\'s Advice',
              _ensureString(appt['doctor_opinion']),
            ),
          ],
        ],
      ),
    );
  }

  // ── Detail Row ──────────────────────────────────────────────────────
  Widget _buildDetailRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: GoogleFonts.manrope(
            color: _textTertiary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: GoogleFonts.manrope(
            color: _textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w500,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  // ── Status Badge ────────────────────────────────────────────────────
  Widget _buildStatusBadge(String? status) {
    Color color;
    Color bgColor;
    String label;
    IconData icon;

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
        color = _textTertiary;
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
      alignment: Alignment.center,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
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
}

