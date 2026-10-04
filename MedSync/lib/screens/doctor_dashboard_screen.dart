import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geoflutterfire_plus/geoflutterfire_plus.dart';
import 'package:shimmer/shimmer.dart';
import '../providers/health_provider.dart';
import '../theme/app_theme.dart';

import 'package:intl/intl.dart';
import 'chat_screen.dart';
import 'doctor_review_screen.dart';
import 'doctor_slot_requests_screen.dart';
import 'doctor_approved_slots_screen.dart';
import 'doctor_clinical_patient_list_screen.dart';
import '../providers/auth_provider.dart' as local_auth;
import 'package:local_auth/local_auth.dart' as biometric_auth;

class DoctorDashboardScreen extends StatelessWidget {
  const DoctorDashboardScreen({super.key});

  // ── Light White & Blue Palette ────────────────────────────────────
  static const Color _primaryBlue = Color(0xFF1565C0);
  static const Color _accentBlue = Color(0xFF1976D2);
  static const Color _cardSurface = Color(0xFFFFFFFF); // cards: white
  static const Color _textPrimary = Color(0xFF0D2137); // main text: deep navy
  static const Color _textSecondary = Color(0xFF1565C0); // sub-text: deep blue
  static const Color _textMuted = Color(0xFF3D5A73); // muted: readable slate
  static const Color _successGreen = Color(0xFF2E7D32);
  static const Color _warningAmber = Color(0xFFE65100);
  static const Color _emergencyRed = Color(0xFFC62828);
  static const Color _dividerColor = Color(0xFFBBD6F5); // border: pale blue

  Future<void> _authenticateAndNavigate(
    BuildContext context,
    Widget screen,
  ) async {
    bool isAuthenticated = false;
    try {
      final biometric_auth.LocalAuthentication localAuth =
          biometric_auth.LocalAuthentication();
      final bool canAuthenticateWithBiometrics =
          await localAuth.canCheckBiometrics;
      final bool canAuthenticate =
          canAuthenticateWithBiometrics || await localAuth.isDeviceSupported();

      if (canAuthenticate) {
        isAuthenticated = await localAuth.authenticate(
          localizedReason: 'Authenticate to access HIPAA records & PHI.',
        );
      } else {
        // Device lacks any security completely — proceed since we can't lock
        isAuthenticated = true;
      }
    } catch (e) {
      debugPrint('Biometric error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Authentication error: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return;
    }

    if (isAuthenticated && context.mounted) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Access Denied. HIPAA verification failed.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Consumer<HealthProvider>(
        builder: (context, provider, child) {
          final isEmergency = provider.isEmergencyMode;
          final currentDocUid = FirebaseAuth.instance.currentUser?.uid;

          return Column(
            children: [
              // ── Sticky Doctor Header ──────────────────────────────────────
              Container(
                padding: EdgeInsets.only(
                  top: topPadding + 14,
                  bottom: 22,
                  left: 20,
                  right: 20,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isEmergency
                        ? const [
                            Color(0xFF7B1010),
                            Color(0xFF9B2020),
                            Color(0xFFB03030),
                          ]
                        : const [
                            Color(0xFF0A3880),
                            Color(0xFF1565C0),
                            Color(0xFF1E88E5),
                          ],
                  ),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(32),
                    bottomRight: Radius.circular(32),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Top Row: Brand + Badge ────────────────────────────
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Logo
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.medical_services_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Brand
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'MedSync',
                                style: GoogleFonts.manrope(
                                  color: Colors.white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  height: 1.1,
                                ),
                              ),
                              Text(
                                'Doctor Portal',
                                style: GoogleFonts.manrope(
                                  color: Colors.white.withValues(alpha: 0.65),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Role badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isEmergency
                                    ? Icons.warning_rounded
                                    : Icons.verified_rounded,
                                color: isEmergency
                                    ? const Color(0xFFFF8A80)
                                    : Colors.white70,
                                size: 13,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                isEmergency ? 'Emergency' : 'On Duty',
                                style: GoogleFonts.manrope(
                                  color: isEmergency
                                      ? const Color(0xFFFF8A80)
                                      : Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),



                    const SizedBox(height: 18),

                    // ── Greeting + Controls Row ──────────────────────────────
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.15),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Greeting
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _getGreeting(),
                                  style: GoogleFonts.manrope(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Consumer<local_auth.AuthProvider>(
                                  builder: (context, auth, _) => Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Dr. ${auth.currentUser?.name ?? 'Doctor'}',
                                        style: GoogleFonts.manrope(
                                          color: Colors.white,
                                          fontSize: 17,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.3,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                        maxLines: 1,
                                      ),
                                      const SizedBox(height: 2),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(
                                            color: Colors.white.withValues(alpha: 0.15),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.stars_rounded,
                                              color: Colors.amber,
                                              size: 14,
                                            ),
                                            const SizedBox(width: 5),
                                            Flexible(
                                              child: Text(
                                                auth.currentUser?.specialization ?? 'Specialist',
                                                style: GoogleFonts.manrope(
                                                  color: Colors.white,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                                maxLines: 1,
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
                          ),
                          const SizedBox(width: 8),
                          // Controls: Emergency + Active status
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Emergency toggle
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.shield_outlined,
                                    color: isEmergency
                                        ? const Color(0xFFEF9A9A)
                                        : Colors.white54,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Emergency',
                                    style: GoogleFonts.manrope(
                                      color: isEmergency
                                          ? const Color(0xFFFF8A80)
                                          : Colors.white54,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Transform.scale(
                                    scale: 0.7,
                                    child: Switch(
                                      value: isEmergency,
                                      onChanged: (_) =>
                                          provider.toggleEmergencyMode(),
                                      activeThumbColor: const Color(0xFFEF5350),
                                      activeTrackColor: const Color(0xFFEF9A9A),
                                      inactiveThumbColor: Colors.white60,
                                      inactiveTrackColor: Colors.white24,
                                    ),
                                  ),
                                ],
                              ),
                              // Active status toggle
                              StreamBuilder<DocumentSnapshot>(
                                stream: FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(FirebaseAuth.instance.currentUser?.uid)
                                    .snapshots(),
                                builder: (context, snapshot) {
                                  bool isActive = false;
                                  if (snapshot.hasData &&
                                      snapshot.data!.data() != null) {
                                    final data = snapshot.data!.data()
                                        as Map<String, dynamic>;
                                    isActive = data['isActive'] == true;
                                  }
                                  return Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: isActive
                                              ? Colors.greenAccent
                                              : Colors.white38,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        isActive ? 'Active' : 'Inactive',
                                        style: GoogleFonts.manrope(
                                          color: isActive
                                              ? Colors.greenAccent
                                              : Colors.white54,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 10,
                                        ),
                                      ),
                                      Transform.scale(
                                        scale: 0.7,
                                        child: Switch(
                                          value: isActive,
                                          onChanged: (val) async {
                                            final uid = FirebaseAuth
                                                .instance.currentUser?.uid;
                                            if (uid != null) {
                                              if (val) {
                                                try {
                                                  bool serviceEnabled =
                                                      await Geolocator
                                                          .isLocationServiceEnabled();
                                                  if (!serviceEnabled) {
                                                    throw Exception(
                                                      'Location services are disabled.',
                                                    );
                                                  }
                                                  LocationPermission
                                                      permission =
                                                      await Geolocator
                                                          .checkPermission();
                                                  if (permission ==
                                                      LocationPermission
                                                          .denied) {
                                                    permission = await Geolocator
                                                        .requestPermission();
                                                    if (permission ==
                                                        LocationPermission
                                                            .denied) {
                                                      throw Exception(
                                                        'Location permissions are denied',
                                                      );
                                                    }
                                                  }
                                                  if (permission ==
                                                      LocationPermission
                                                          .deniedForever) {
                                                    throw Exception(
                                                      'Location permissions are permanently denied.',
                                                    );
                                                  }
                                                  Position position =
                                                      await Geolocator
                                                          .getCurrentPosition();
                                                  final geoFirePoint =
                                                      GeoFirePoint(
                                                        GeoPoint(
                                                          position.latitude,
                                                          position.longitude,
                                                        ),
                                                      );
                                                  Map<String, dynamic>
                                                      addressMap = {};
                                                  try {
                                                    List<Placemark> placemarks =
                                                        await Geocoding()
                                                            .placemarkFromCoordinates(
                                                              position.latitude,
                                                              position.longitude,
                                                            );
                                                    if (placemarks.isNotEmpty) {
                                                      Placemark place =
                                                          placemarks[0];
                                                      addressMap = {
                                                        'full':
                                                            '${place.street ?? ''}, ${place.subLocality ?? ''}, ${place.locality ?? ''}, ${place.administrativeArea ?? ''} ${place.postalCode ?? ''}'
                                                                .replaceAll(
                                                                  RegExp(
                                                                    r',\s*,',
                                                                  ),
                                                                  ',',
                                                                )
                                                                .trim(),
                                                        'city':
                                                            place.locality ?? '',
                                                        'state':
                                                            place
                                                                .administrativeArea ??
                                                            '',
                                                        'pincode':
                                                            place.postalCode ??
                                                            '',
                                                      };
                                                      if (addressMap['full']
                                                          .startsWith(',')) {
                                                        addressMap['full'] =
                                                            addressMap['full']
                                                                .substring(1)
                                                                .trim();
                                                      }
                                                    }
                                                  } catch (e) {
                                                    debugPrint(
                                                      'Reverse geocoding failed: $e',
                                                    );
                                                  }
                                                  await FirebaseFirestore
                                                      .instance
                                                      .collection('users')
                                                      .doc(uid)
                                                      .update({
                                                        'isActive': val,
                                                        'location':
                                                            geoFirePoint.data,
                                                        if (addressMap
                                                            .isNotEmpty)
                                                          'address': addressMap,
                                                      });
                                                } catch (e) {
                                                  if (context.mounted) {
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      SnackBar(
                                                        content: Text(
                                                          'Failed to get location: $e. Cannot activate.',
                                                        ),
                                                      ),
                                                    );
                                                  }
                                                }
                                              } else {
                                                FirebaseFirestore.instance
                                                    .collection('users')
                                                    .doc(uid)
                                                    .update({'isActive': val});
                                              }
                                            }
                                          },
                                          activeThumbColor: Colors.greenAccent,
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ── Scrollable Body ───────────────────────────────────────────
              Expanded(
                child: Container(
                  color: AppTheme.backgroundColor,
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                    slivers: [
                      const SliverToBoxAdapter(child: SizedBox(height: 8)),

                      if (isEmergency)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 960,
                                ),
                                child: _buildEmergencyBanner(),
                              ),
                            ),
                          ),
                        ),



                      const SliverToBoxAdapter(child: SizedBox(height: 24)),

                      SliverToBoxAdapter(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 960),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: _buildSectionHeader(
                                'Emergency Voice Requests',
                                Icons.record_voice_over_rounded,
                                _emergencyRed,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SliverToBoxAdapter(child: SizedBox(height: 12)),

                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: 200,
                          child: StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('appointments')
                                .where('type', isEqualTo: 'voice_call')
                                .where('status', isEqualTo: 'awaiting_review')
                                .snapshots(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  physics: const NeverScrollableScrollPhysics(),
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  itemCount: 3,
                                  itemBuilder: (context, index) {
                                    return Shimmer.fromColors(
                                      baseColor: Colors.grey.shade200,
                                      highlightColor: Colors.white,
                                      child: Container(
                                        width: 240,
                                        margin: const EdgeInsets.only(right: 14),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                      ),
                                    );
                                  },
                                );
                              }
                              final docs = snapshot.data?.docs ?? [];
                              if (docs.isEmpty) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: _buildEmptyState(
                                    'No incoming SOS calls',
                                    Icons.phone_callback_rounded,
                                  ),
                                );
                              }
                              return ListView.builder(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                itemCount: docs.length,
                                itemBuilder: (context, index) {
                                  final appt =
                                      docs[index].data()
                                          as Map<String, dynamic>;
                                  return _buildVoiceReviewCard(
                                    context,
                                    docs[index].id,
                                    appt,
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ),

                      const SliverToBoxAdapter(child: SizedBox(height: 24)),

                      SliverToBoxAdapter(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 960),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: _buildSectionHeader(
                                'Pending AI Consultations',
                                Icons.manage_search_rounded,
                                _accentBlue,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SliverToBoxAdapter(child: SizedBox(height: 12)),

                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: 200,
                          child: StreamBuilder<QuerySnapshot>(
                            stream: isEmergency
                                ? FirebaseFirestore.instance
                                      .collection('appointments')
                                      .where(
                                        'status',
                                        isEqualTo: 'awaiting_review',
                                      )
                                      .snapshots()
                                : FirebaseFirestore.instance
                                      .collection('appointments')
                                      .where(
                                        'doctorId',
                                        isEqualTo: currentDocUid,
                                      )
                                      .where(
                                        'status',
                                        isEqualTo: 'awaiting_review',
                                      )
                                      .snapshots(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  physics: const NeverScrollableScrollPhysics(),
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  itemCount: 3,
                                  itemBuilder: (context, index) {
                                    return Shimmer.fromColors(
                                      baseColor: Colors.grey.shade200,
                                      highlightColor: Colors.white,
                                      child: Container(
                                        width: 240,
                                        margin: const EdgeInsets.only(right: 14),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                      ),
                                    );
                                  },
                                );
                              }
                              final docs = snapshot.data?.docs ?? [];
                              if (docs.isEmpty) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: _buildEmptyState(
                                    'No pending reviews',
                                    Icons.pending_actions_rounded,
                                  ),
                                );
                              }
                              return ListView.builder(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                itemCount: docs.length,
                                itemBuilder: (context, index) {
                                  final appt =
                                      docs[index].data()
                                          as Map<String, dynamic>;
                                  return _buildReviewCard(
                                    context,
                                    docs[index].id,
                                    appt,
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ),

                      const SliverToBoxAdapter(child: SizedBox(height: 24)),

                      SliverToBoxAdapter(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 960),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: _buildSectionHeader(
                                'Clinical Reviews',
                                Icons.biotech_rounded,
                                _successGreen,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SliverToBoxAdapter(child: SizedBox(height: 12)),

                      SliverToBoxAdapter(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 960),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: InkWell(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          DoctorClinicalPatientListScreen(
                                            currentDocUid: currentDocUid ?? '',
                                          ),
                                    ),
                                  );
                                },
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: _cardSurface,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: _successGreen.withValues(
                                        alpha: 0.35,
                                      ),
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: _successGreen.withValues(
                                          alpha: 0.08,
                                        ),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                      BoxShadow(
                                        color: _dividerColor.withValues(
                                          alpha: 0.6,
                                        ),
                                        blurRadius: 4,
                                        offset: const Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 52,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          color: _successGreen.withValues(
                                            alpha: 0.12,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.shield_rounded,
                                          color: _successGreen,
                                          size: 28,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Patient List Data',
                                              style: GoogleFonts.manrope(
                                                color: _textPrimary,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Access HIPAA Compliant Clinical Reviews',
                                              style: GoogleFonts.manrope(
                                                color: _textMuted.withValues(
                                                  alpha: 0.8,
                                                ),
                                                fontSize: 13,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(
                                        Icons.arrow_forward_ios_rounded,
                                        color: _successGreen,
                                        size: 16,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SliverToBoxAdapter(child: SizedBox(height: 24)),

                      SliverToBoxAdapter(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 960),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: _buildSectionHeader(
                                'Confirmed Queue',
                                Icons.playlist_add_check_circle_rounded,
                                _textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SliverToBoxAdapter(child: SizedBox(height: 12)),

                      // ── Confirmed Queue list (sliver) ──
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('appointments')
                            .where('doctorId', isEqualTo: currentDocUid)
                            .where('status', isEqualTo: 'confirmed')
                            .orderBy('time', descending: false)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return SliverToBoxAdapter(
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 960),
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                                    child: Column(
                                      children: List.generate(3, (index) {
                                        return Padding(
                                          padding: const EdgeInsets.only(bottom: 12),
                                          child: Shimmer.fromColors(
                                            baseColor: Colors.grey.shade200,
                                            highlightColor: Colors.white,
                                            child: Container(
                                              height: 120,
                                              width: double.infinity,
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius: BorderRadius.circular(16),
                                              ),
                                            ),
                                          ),
                                        );
                                      }),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }
                          final docs = snapshot.data?.docs ?? [];
                          if (docs.isEmpty) {
                            return SliverToBoxAdapter(
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 960,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 32,
                                    ),
                                    child: Column(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(16),
                                          decoration: BoxDecoration(
                                            color: _primaryBlue.withValues(
                                              alpha: 0.08,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            Icons.calendar_today_rounded,
                                            size: 40,
                                            color: _textMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          'No confirmed appointments',
                                          style: GoogleFonts.manrope(
                                            color: _textMuted.withValues(
                                              alpha: 0.6,
                                            ),
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }
                          return SliverToBoxAdapter(
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 960,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    24,
                                  ),
                                  child: Column(
                                    children: List.generate(docs.length, (
                                      index,
                                    ) {
                                      final appt =
                                          docs[index].data()
                                              as Map<String, dynamic>;
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 8,
                                        ),
                                        child: _buildAppointmentTile(
                                          context,
                                          appt,
                                        ),
                                      );
                                    }),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 120)),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ── Header Pill Button Helper ──
  Widget _headerPillButton({
    required IconData icon,
    required String label,
    required Color badgeColor,
    required int count,
    required VoidCallback onTap,
    Color? badgeTextColor,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 16),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.manrope(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$count',
                    style: GoogleFonts.manrope(
                      color: badgeTextColor ?? Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ── Section Header ──
  Widget _buildSectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: GoogleFonts.manrope(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _textPrimary,
            letterSpacing: 0.1,
          ),
        ),
      ],
    );
  }

  // ── Empty State ──
  Widget _buildEmptyState(String message, IconData icon) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _primaryBlue.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: _textMuted, size: 28),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: GoogleFonts.manrope(
              color: _textMuted.withValues(alpha: 0.7),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ── Emergency Banner ──
  Widget _buildEmergencyBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _emergencyRed.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _emergencyRed.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: _emergencyRed.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.notification_important_rounded,
              color: _emergencyRed,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DISASTER MODE ACTIVE',
                  style: GoogleFonts.manrope(
                    color: _emergencyRed,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Prioritizing surge cases across all departments',
                  style: GoogleFonts.manrope(
                    color: _emergencyRed.withValues(alpha: 0.65),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning ☀️';
    if (hour < 17) return 'Good Afternoon 🌤️';
    return 'Good Evening 🌙';
  }

  // ── Voice Review Card ──
  Widget _buildVoiceReviewCard(
    BuildContext context,
    String id,
    Map<String, dynamic> appt,
  ) {
    const Color emergencyRed = Color(0xFFC62828);
    const Color cardSurface = Color(0xFFFFFFFF);
    const Color textMuted = Color(0xFF3D5A73);
    const Color textPrimary = Color(0xFF0D2137);

    final hasTranslation =
        appt['voiceTranscriptEn'] != null &&
        (appt['voiceTranscriptEn'] as String).isNotEmpty &&
        appt['voiceTranscriptEn'] != appt['voiceTranscript'];

    return Container(
      width: 240,
      margin: const EdgeInsets.only(right: 14),
      child: InkWell(
        onTap: () => _authenticateAndNavigate(
          context,
          DoctorReviewScreen(appointmentId: id, appointmentData: appt),
        ),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: emergencyRed.withValues(alpha: 0.18),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: emergencyRed.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.phone_in_talk_rounded,
                      color: emergencyRed,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      appt['patientName'] ?? 'Voice Caller',
                      style: GoogleFonts.manrope(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: emergencyRed,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                children: [
                  Icon(Icons.description_outlined, color: textMuted, size: 12),
                  const SizedBox(width: 4),
                  Text(
                    'AI Transcript Summary',
                    style: GoogleFonts.manrope(
                      color: textMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _ensureString(
                  appt['ai_medicine'] ??
                      appt['patientSymptoms'] ??
                      'Listening to recording...',
                ),
                style: GoogleFonts.manrope(
                  color: textPrimary,
                  fontSize: 11,
                  height: 1.3,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),
              if (hasTranslation)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2196F3).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: const Color(0xFF2196F3).withValues(alpha: 0.3),
                        width: 0.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.translate_rounded,
                          color: Color(0xFF2196F3),
                          size: 10,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          'Translation Available',
                          style: GoogleFonts.manrope(
                            color: Color(0xFF2196F3),
                            fontSize: 8,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: emergencyRed.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.emergency_rounded,
                      color: emergencyRed,
                      size: 10,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'VOICE SOS',
                      style: GoogleFonts.manrope(
                        color: emergencyRed,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Review Card (AI Consultations) ──
  Widget _buildReviewCard(
    BuildContext context,
    String id,
    Map<String, dynamic> appt,
  ) {
    return Container(
      width: 240,
      margin: const EdgeInsets.only(right: 14),
      child: InkWell(
        onTap: () => _authenticateAndNavigate(
          context,
          DoctorReviewScreen(appointmentId: id, appointmentData: appt),
        ),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _cardSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _warningAmber.withValues(alpha: 0.18),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: _warningAmber.withValues(alpha: 0.12),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _accentBlue.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      appt['patientName']?[0] ?? 'P',
                      style: GoogleFonts.manrope(
                        color: _accentBlue,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      appt['patientName'] ?? 'Unknown',
                      style: GoogleFonts.manrope(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: _textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    color: _accentBlue,
                    size: 12,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'AI Suggestion',
                    style: GoogleFonts.manrope(
                      color: _accentBlue,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _ensureString(appt['ai_medicine']),
                style: GoogleFonts.manrope(
                  color: _textPrimary,
                  fontSize: 12,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _warningAmber.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _warningAmber.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.pending_actions_rounded,
                      color: _warningAmber,
                      size: 10,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'NEEDS REVIEW',
                      style: GoogleFonts.manrope(
                        color: _warningAmber,
                        fontSize: 12,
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
      ),
    );
  }

  // ── Appointment Tile (Confirmed Queue) ──
  Widget _buildAppointmentTile(
    BuildContext context,
    Map<String, dynamic> appt,
  ) {
    final DateTime time = DateTime.parse(appt['time']);
    final auth = Provider.of<local_auth.AuthProvider>(context, listen: false);

    return Container(
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
        boxShadow: [
          BoxShadow(
            color: _primaryBlue.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            // Blue left accent strip
            Container(
              width: 4,
              decoration: const BoxDecoration(
                color: Color(0xFF1565C0),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                ),
              ),
            ),
            Expanded(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                leading: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _primaryBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    appt['patientName']?[0] ?? 'P',
                    style: GoogleFonts.manrope(
                      color: _accentBlue,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                title: Text(
                  appt['patientName'] ?? 'Unknown',
                  style: GoogleFonts.manrope(
                    fontWeight: FontWeight.w600,
                    color: _textPrimary,
                    fontSize: 14,
                  ),
                ),
                subtitle: Row(
                  children: [
                    Icon(Icons.schedule_rounded, color: _textMuted, size: 12),
                    const SizedBox(width: 4),
                    Text(
                      DateFormat('hh:mm a').format(time),
                      style: GoogleFonts.manrope(
                        color: _textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: _primaryBlue.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: IconButton(
                        icon: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          color: _accentBlue,
                          size: 18,
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ChatScreen(
                                otherUserId: appt['patientId'],
                                otherUserName: appt['patientName'],
                                myName: auth.currentUser?.name ?? 'Doctor',
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _successGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.task_alt_rounded,
                            color: _successGreen,
                            size: 10,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'CONFIRMED',
                            style: GoogleFonts.manrope(
                              color: _successGreen,
                              fontSize: 12,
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
            ),
          ],
        ),
      ),
    );
  }

  String _ensureString(dynamic value) {
    if (value == null) return 'Check advice...';
    if (value is String) return value;
    if (value is List) return value.join(', ');
    return value.toString();
  }
}
