import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../providers/health_provider.dart';
import '../providers/auth_provider.dart' as local_auth;
import '../theme/app_theme.dart';
import 'registration_screen.dart';
import 'token_confirmation_screen.dart';
import 'chat_screen.dart';
import 'slot_booking_screen.dart';
import '../services/pdf_service.dart';

class PatientDashboardScreen extends StatelessWidget {
  const PatientDashboardScreen({super.key});

  Widget _buildAvailableSlotsRow(BuildContext context) {
    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection('slots')
          .where('assignmentStatus', isEqualTo: 'approved')
          .where('isAvailable', isEqualTo: true)
          .limit(10)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 100,
            child: Center(child: CircularProgressIndicator(color: _lavenderDeep, strokeWidth: 2)),
          );
        }

        final now = DateTime.now();
        final docs = snapshot.data?.docs.where((doc) {
          try {
            final dt = DateTime.parse(doc.get('dateTime'));
            return dt.isAfter(now);
          } catch(e) { return false; }
        }).toList() ?? [];

        if (docs.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: _softCard(),
            child: const Text(
              'No slots available at the moment.',
              style: TextStyle(color: _textTertiary, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          );
        }

        return SizedBox(
          height: 130,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: docs.length,
            padding: const EdgeInsets.only(right: 20),
            itemBuilder: (context, index) {
              final slot = docs[index].data() as Map<String, dynamic>;
              final slotId = docs[index].id;
              final dt = DateTime.parse(slot['dateTime']);
              
              return Container(
                width: 160,
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.all(16),
                decoration: _softCard(borderColor: _lavenderLight.withOpacity(0.5)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dr. ${slot['doctorName'] ?? 'Doctor'}',
                      style: const TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      slot['doctorSpecialization'] ?? 'Specialist',
                      style: const TextStyle(color: _textTertiary, fontSize: 11),
                      maxLines: 1,
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        const Icon(Icons.access_time, size: 12, color: _lavenderDeep),
                        const SizedBox(width: 4),
                        Text(
                          DateFormat('MMM d, h:mm a').format(dt),
                          style: const TextStyle(color: _lavenderDeep, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () {
                        // Navigate to booking with doctor data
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
                            )
                          )
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        decoration: BoxDecoration(
                          color: _lavenderDeep.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: const Text('Book Now', style: TextStyle(color: _lavenderDeep, fontSize: 10, fontWeight: FontWeight.bold)),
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

  // ── Deeper Lavender + Shine palette ───────────────────────────────────
  static const Color _lavenderDeep = Color(0xFF5B3FA0);
  static const Color _lavenderVibrant = Color(0xFF6E52B5);
  static const Color _lavenderMid = Color(0xFF8A72CC);
  static const Color _lavenderLight = Color(0xFFC4B8E3);
  static const Color _lavenderPale = Color(0xFFEDE8F7);
  static const Color _lavenderBg = Color(0xFFF3F0FA);
  static const Color _white = Colors.white;
  static const Color _textPrimary = Color(0xFF1E1640);
  static const Color _textSecondary = Color(0xFF4A3D6E);
  static const Color _textTertiary = Color(0xFF8D80AC);
  static const Color _cardBorder = Color(0xFFDDD5F0);
  static const Color _successGreen = Color(0xFF2EA66A);
  static const Color _warningAmber = Color(0xFFD4920A);
  static const Color _infoBlue = Color(0xFF4A7FCC);
  static const Color _errorRed = Color(0xFFC44D4D);

  BoxDecoration _softCard({Color? borderColor}) => BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor ?? _cardBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: _lavenderDeep.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<local_auth.AuthProvider>(context);
    final health = Provider.of<HealthProvider>(context);
    final user = auth.currentUser;
    final patient = health.currentPatient;

    return Scaffold(
      backgroundColor: _lavenderBg,
      body: Column(
        children: [
          // ── Sticky Header ───────────────────────────────────────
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
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 20),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // ── Book Appointment Card ────────────────────
                        _buildActionCard(
                          context,
                          title: 'Book Appointment',
                          subtitle: 'AI-driven specialist matching',
                          icon: Icons.event_note_rounded,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) =>
                                    const RegistrationScreen()),
                          ),
                        ),
                        const SizedBox(height: 28),

                        // ── Active Token ─────────────────────────────
                        if (patient != null &&
                            patient.tokenId != null) ...[
                          _buildSectionTitle('Active Token'),
                          const SizedBox(height: 12),
                          _buildTokenCard(context, patient),
                          const SizedBox(height: 28),
                        ],

                        // ── Available Slots ─────────────────────────────
                        _buildSectionTitle('Available Slots'),
                        const SizedBox(height: 12),
                        _buildAvailableSlotsRow(context),
                        const SizedBox(height: 28),

                        // ── Appointments ─────────────────────────────
                        _buildSectionTitle('Your Appointments'),
                        const SizedBox(height: 12),
                        _buildAppointmentsList(context, user),
                        const SizedBox(height: 32),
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
            color: const Color(0xFF4A2E8F).withOpacity(0.4),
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
                      color: _white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                      border:
                          Border.all(color: _white.withOpacity(0.1), width: 1),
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
                      const Text(
                        'MedSync',
                        style: TextStyle(
                          color: _white,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      Text(
                        'Patient Portal',
                        style: TextStyle(
                          color: _white.withOpacity(0.65),
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // Notification + Avatar
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(13),
                      border:
                          Border.all(color: _white.withOpacity(0.08), width: 1),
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
                                  color: const Color(0xFF4A2E8F), width: 1.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(13),
                      border:
                          Border.all(color: _white.withOpacity(0.2), width: 1.5),
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      color: _white,
                      size: 22,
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
              color: _white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _white.withOpacity(0.12)),
            ),
            child: Row(
              children: [
                // Greeting text
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getGreeting(),
                        style: TextStyle(
                          color: _white.withOpacity(0.7),
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.name ?? 'Welcome',
                        style: const TextStyle(
                          color: _white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _white.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _white.withOpacity(0.1)),
                        ),
                        child: Text(
                          'Account ID: ${user?.accountId ?? user?.uid ?? 'N/A'}',
                          style: TextStyle(
                            color: _white.withOpacity(0.8),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      // ── Active Patient Badge (high contrast) ──────
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: _successGreen,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: _successGreen.withOpacity(0.4),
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
                                color: _white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: _white.withOpacity(0.6),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 7),
                            const Text(
                              'Active Patient',
                              style: TextStyle(
                                color: _white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Date block
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: _white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                    border:
                        Border.all(color: _white.withOpacity(0.08), width: 1),
                  ),
                  child: Column(
                    children: [
                      Text(
                        DateFormat('MMM').format(DateTime.now()).toUpperCase(),
                        style: TextStyle(
                          color: _white.withOpacity(0.65),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                      Text(
                        DateFormat('d').format(DateTime.now()),
                        style: const TextStyle(
                          color: _white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        DateFormat('EEE').format(DateTime.now()),
                        style: TextStyle(
                          color: _white.withOpacity(0.55),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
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
  Widget _buildSectionTitle(String title) {
    return Row(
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
          style: const TextStyle(
            color: _textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 17,
            letterSpacing: -0.2,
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
              colors: [
                Color(0xFF5B3FA0),
                Color(0xFF7355B8),
                Color(0xFF8568C9),
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: _lavenderDeep.withOpacity(0.35),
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
                  color: _white.withOpacity(0.18),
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
                      style: const TextStyle(
                        color: _white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: _white.withOpacity(0.7),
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
                  color: _white.withOpacity(0.15),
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
              builder: (context) => const TokenConfirmationScreen()),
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
                      style: const TextStyle(
                        color: _textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Tap to view details',
                      style: TextStyle(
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
            padding: const EdgeInsets.all(24),
            decoration: _softCard(borderColor: _errorRed.withOpacity(0.3)),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _errorRed.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.warning_amber_rounded,
                      color: _errorRed, size: 22),
                ),
                const SizedBox(height: 12),
                Text(
                  'Error loading appointments: ${snapshot.error}',
                  style: const TextStyle(
                      color: _errorRed, fontSize: 12, height: 1.4),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: CircularProgressIndicator(
                color: _lavenderDeep,
                strokeWidth: 2.5,
              ),
            ),
          );
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return Container(
            padding:
                const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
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
                const Text(
                  'No appointments yet',
                  style: TextStyle(
                    color: _textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Book your first appointment to get started',
                  style: TextStyle(color: _textTertiary, fontSize: 13),
                ),
              ],
            ),
          );
        }
        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 14),
          itemBuilder: (context, index) {
            final appt = docs[index].data() as Map<String, dynamic>;
            return _buildAppointmentCard(context, appt);
          },
        );
      },
    );
  }

  // ── Appointment Card ────────────────────────────────────────────────
  Widget _buildAppointmentCard(
      BuildContext context, Map<String, dynamic> appt) {
    final DateTime time = DateTime.parse(appt['time']);
    final auth =
        Provider.of<local_auth.AuthProvider>(context, listen: false);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _softCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Date block
              Container(
                width: 54,
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                decoration: BoxDecoration(
                  color: _lavenderPale,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _lavenderLight, width: 1),
                ),
                child: Column(
                  children: [
                    Text(
                      DateFormat('MMM').format(time).toUpperCase(),
                      style: const TextStyle(
                        color: _lavenderDeep,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormat('d').format(time),
                      style: const TextStyle(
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
                      'Dr. ${appt['doctorName']}',
                      style: const TextStyle(
                        color: _textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 13, color: _textTertiary),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            appt['hospitalName'],
                            style: const TextStyle(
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
                        const Icon(Icons.schedule_rounded,
                            size: 13, color: _lavenderDeep),
                        const SizedBox(width: 4),
                        Text(
                          DateFormat('hh:mm a').format(time),
                          style: const TextStyle(
                            color: _lavenderDeep,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Chat button
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _lavenderPale,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _lavenderLight, width: 1),
                ),
                child: IconButton(
                  icon: const Icon(Icons.forum_outlined,
                      color: _lavenderDeep, size: 18),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ChatScreen(
                          otherUserId: appt['doctorId'],
                          otherUserName: appt['doctorName'],
                          myName: auth.currentUser?.name ?? 'Patient',
                        ),
                      ),
                    );
                  },
                  padding: EdgeInsets.zero,
                ),
              ),
              const SizedBox(width: 10),
              _buildStatusBadge(appt['status']),
            ],
          ),
          if (appt['status'] == 'resolved_remote') ...[
            const SizedBox(height: 16),
            _buildPrescriptionSection(appt),
          ],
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
        color: _lavenderPale.withOpacity(0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _lavenderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.description_outlined,
                      color: _lavenderDeep, size: 18),
                  SizedBox(width: 8),
                  Text(
                    'Medical Prescription',
                    style: TextStyle(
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
                  color: _lavenderDeep.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: _lavenderDeep.withOpacity(0.15), width: 1),
                ),
                child: IconButton(
                  icon: const Icon(Icons.file_download_outlined,
                      color: _lavenderDeep, size: 16),
                  onPressed: () => PdfService.generatePrescriptionPdf(
                      appointmentData: appt),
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
            _buildDetailRow('Doctor\'s Advice', _ensureString(appt['doctor_opinion'])),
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
          style: const TextStyle(
            color: _textTertiary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 12),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}