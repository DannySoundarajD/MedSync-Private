import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geoflutterfire_plus/geoflutterfire_plus.dart';
import '../providers/auth_provider.dart';
import '../providers/health_provider.dart';
import '../services/audit_service.dart';
import 'hospital_slot_management_screen.dart';
import 'resource_management_screen.dart';
import 'hipaa_data_entry_screen.dart';
import 'compliance_status_screen.dart';

class HospitalDashboardScreen extends StatefulWidget {
  const HospitalDashboardScreen({super.key});

  @override
  State<HospitalDashboardScreen> createState() =>
      _HospitalDashboardScreenState();
}

class _HospitalDashboardScreenState extends State<HospitalDashboardScreen> {
  // ── Teal + White Modern Healthcare Palette ──
  static const Color _tealPrimary = Color(0xFF00897B);
  static const Color _tealDark = Color(0xFF00695C);
  static const Color _tealDeep = Color(0xFF004D40);
  static const Color _tealLight = Color(0xFF4DB6AC);
  static const Color _tealAccent = Color(0xFF1DE9B6);
  static const Color _bgWhite = Color(0xFFF5F9F8);
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _surfaceGrey = Color(0xFFF0F4F3);
  static const Color _textPrimary = Color(0xFF1A2E2A);
  static const Color _textSecondary = Color(0xFF5F7B74);
  static const Color _textMuted = Color(0xFF9CB0A9);
  static const Color _borderLight = Color(0xFFE0EDEA);
  static const Color _shadowColor = Color(0x0D004D40);

  @override
  void initState() {
    super.initState();
    // Log dashboard access for HIPAA audit
    AuditService.log(action: 'viewed', resource: 'hospital_dashboard');
  }

  Future<void> _authenticateAndNavigate(Widget screen) async {
    if (mounted) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final hospital = auth.currentUser;

    return Scaffold(
      backgroundColor: _bgWhite,
      body: Column(
        children: [
          _buildHeader(context, hospital),
          Expanded(
            child: RefreshIndicator(
              color: _tealPrimary,
              onRefresh: () async => setState(() {}),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 28),

                        // ── Live KPI Strip ──
                        if (hospital?.uid != null)
                          _buildLiveKpiStrip(hospital!.uid),

                        const SizedBox(height: 28),

                        // ── Quick Stats Row ──
                        if (hospital?.uid != null)
                          _buildStatsRow(hospital!.uid),

                        const SizedBox(height: 28),

                        // ── Core Management Section ──
                        _buildSectionHeader('Core Management'),
                        const SizedBox(height: 12),

                        LayoutBuilder(
                          builder: (context, constraints) {
                            int crossAxisCount = constraints.maxWidth > 800
                                ? 4
                                : 2;
                            return GridView.count(
                              crossAxisCount: crossAxisCount,
                              padding: EdgeInsets.zero,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 14,
                              childAspectRatio: constraints.maxWidth > 800
                                  ? 1.5
                                  : 1.05,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              children: [
                                _buildDashboardCard(
                                  context,
                                  icon: Icons.event_note_rounded,
                                  title: 'Slot Management',
                                  subtitle: 'Schedule & Assign',
                                  iconBgColor: const Color(0xFFE0F2F1),
                                  iconColor: _tealDark,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const HospitalSlotManagementScreen(),
                                    ),
                                  ),
                                ),
                                _buildDashboardCard(
                                  context,
                                  icon: Icons.admin_panel_settings_rounded,
                                  title: 'HIPAA Entry',
                                  subtitle: 'Secure Data Upload',
                                  iconBgColor: const Color(0xFFFFEBEE),
                                  iconColor: const Color(0xFFC62828),
                                  onTap: () => _authenticateAndNavigate(
                                    const HIPAADataEntryScreen(),
                                  ),
                                ),
                                _buildDashboardCard(
                                  context,
                                  icon: Icons.analytics_rounded,
                                  title: 'Resource Usage',
                                  subtitle: 'Monitor Assets',
                                  iconBgColor: const Color(0xFFE8F5E9),
                                  iconColor: const Color(0xFF2E7D32),
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const ResourceManagementScreen(),
                                    ),
                                  ),
                                ),
                                _buildDashboardCard(
                                  context,
                                  icon: Icons.verified_user_rounded,
                                  title: 'Compliance',
                                  subtitle: 'HIPAA Status',
                                  iconBgColor: const Color(0xFFE3F2FD),
                                  iconColor: const Color(0xFF1565C0),
                                  onTap: () => _authenticateAndNavigate(
                                    const ComplianceStatusScreen(),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),

                        const SizedBox(height: 28),

                        // ── Pending Records Alert ──
                        if (hospital?.uid != null)
                          _buildPendingRecordsAlert(hospital!.uid),

                        const SizedBox(height: 120),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

  // ══════════════════════════════════════════════
  // ── LIVE KPI STRIP (real-time Firestore) ──
  // ══════════════════════════════════════════════
  Widget _buildLiveKpiStrip(String hospitalId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('slots')
          .where('hospitalId', isEqualTo: hospitalId)
          .snapshots(),
      builder: (context, slotsSnap) {
        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('medical_records')
              .where('hospitalId', isEqualTo: hospitalId)
              .snapshots(),
          builder: (context, recordsSnap) {
            final slots = slotsSnap.data?.docs ?? [];
            final records = recordsSnap.data?.docs ?? [];

            final totalSlots = slots.length;
            final totalBooked = slots.fold<int>(0, (total, doc) {
              final d = doc.data() as Map<String, dynamic>;
              return total + ((d['bookedCount'] ?? 0) as int);
            });

            final pendingRecords = records.where((doc) {
              final d = doc.data() as Map<String, dynamic>;
              return d['status'] == 'awaiting_doctor_validation';
            }).length;

            final approvedRecords = records.where((doc) {
              final d = doc.data() as Map<String, dynamic>;
              return d['status'] == 'approved' || d['status'] == 'finalized';
            }).length;

            final complianceScore = records.isEmpty
                ? 100.0
                : (approvedRecords / records.length * 100);

            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _tealDeep.withValues(alpha: 0.06),
                    _tealPrimary.withValues(alpha: 0.03),
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _borderLight),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _kpiItem(
                    Icons.event_available_rounded,
                    '$totalBooked',
                    'Booked\nToday',
                    _tealPrimary,
                  ),
                  _kpiDivider(),
                  _kpiItem(
                    Icons.schedule_rounded,
                    '$totalSlots',
                    'Active\nSlots',
                    _tealDark,
                  ),
                  _kpiDivider(),
                  _kpiItem(
                    Icons.pending_actions_rounded,
                    '$pendingRecords',
                    'Records\nPending',
                    Colors.orangeAccent,
                  ),
                  _kpiDivider(),
                  _kpiItem(
                    Icons.shield_rounded,
                    '${complianceScore.toStringAsFixed(0)}%',
                    'HIPAA\nScore',
                    complianceScore >= 80
                        ? const Color(0xFF2E7D32)
                        : complianceScore >= 50
                        ? Colors.orangeAccent
                        : Colors.redAccent,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _kpiItem(IconData icon, String value, String label, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        SizedBox(height: 6),
        Text(
          value,
          style: GoogleFonts.manrope(
            color: color,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.manrope(
            color: _textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _kpiDivider() => Container(width: 1, height: 40, color: _borderLight);

  // ── Real-time Stats Row ──
  Widget _buildStatsRow(String hospitalId) {
    return FutureBuilder<Map<String, dynamic>>(
      future: Provider.of<HealthProvider>(
        context,
        listen: false,
      ).getHospitalStats(hospitalId),
      builder: (context, snap) {
        final stats = snap.data ?? {};
        final waiting = stats['waitingNow'] ?? 0;
        final activeDocs = stats['activeDoctors'] ?? 0;
        final emergs = stats['emergencies'] ?? 0;

        return Row(
          children: [
            Expanded(
              child: _buildStatMiniCard(
                'WAITING',
                '$waiting',
                Icons.people_alt_rounded,
                Colors.orangeAccent,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatMiniCard(
                'DOCTORS ON',
                '$activeDocs',
                Icons.medical_services_rounded,
                _tealPrimary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatMiniCard(
                'EMERGENCIES',
                '$emergs',
                Icons.emergency_rounded,
                Colors.redAccent,
              ),
            ),
          ],
        );
      },
    );
  }

  // ── Pending HIPAA Records Banner ──
  Widget _buildPendingRecordsAlert(String hospitalId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('medical_records')
          .where('hospitalId', isEqualTo: hospitalId)
          .where('status', isEqualTo: 'awaiting_doctor_validation')
          .snapshots(),
      builder: (context, snap) {
        final count = snap.data?.docs.length ?? 0;
        if (count == 0) return const SizedBox.shrink();

        return GestureDetector(
          onTap: () => _authenticateAndNavigate(const ComplianceStatusScreen()),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.orangeAccent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.orangeAccent.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orangeAccent.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.notification_important_rounded,
                    color: Colors.orangeAccent,
                    size: 18,
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$count Records Awaiting Doctor Review',
                        style: GoogleFonts.manrope(
                          color: Colors.orangeAccent,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tap to view Compliance Status',
                        style: GoogleFonts.manrope(color: _textMuted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Colors.orangeAccent,
                  size: 13,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ══════════════════════════════════════════════
  // ── PREMIUM HEADER WITH TEAL GRADIENT ──
  // ══════════════════════════════════════════════
  Widget _buildHeader(BuildContext context, dynamic hospital) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_tealDeep, _tealPrimary, _tealLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
        boxShadow: [
          BoxShadow(
            color: _tealDeep.withValues(alpha: 0.3),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: _tealPrimary.withValues(alpha: 0.15),
            blurRadius: 40,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Background decorative circles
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
          // Content
          Padding(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 16,
              bottom: 24,
              left: 24,
              right: 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                          width: 1,
                        ),
                      ),
                      child: const Icon(
                        Icons.local_hospital_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MedSync',
                          style: GoogleFonts.manrope(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            height: 1.0,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Hospital Portal',
                          style: GoogleFonts.manrope(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                            height: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 18,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.15),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            _getInitials(hospital?.name ?? 'HA'),
                            style: GoogleFonts.manrope(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              hospital?.name ?? 'Hospital Admin',
                              style: GoogleFonts.manrope(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                                height: 1.1,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 2),
                            Text(
                              _getGreeting(),
                              style: GoogleFonts.manrope(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.3,
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 12),
                      StreamBuilder<DocumentSnapshot>(
                        stream: hospital?.uid != null ? FirebaseFirestore.instance.collection('users').doc(hospital!.uid).snapshots() : const Stream.empty(),
                        builder: (context, snapshot) {
                          bool isActive = false;
                          if (snapshot.hasData && snapshot.data!.data() != null) {
                            final data = snapshot.data!.data() as Map<String, dynamic>;
                            isActive = data['isActive'] == true;
                          }
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isActive ? 'ACTIVE' : 'INACTIVE',
                                style: GoogleFonts.manrope(
                                  color: isActive ? Colors.greenAccent : Colors.white70,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 10,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(height: 4),
                              SizedBox(
                                height: 28,
                                child: Transform.scale(
                                  scale: 0.75,
                                  child: Switch(
                                    value: isActive,
                                  onChanged: (val) async {
                                    final uid = hospital?.uid;
                                    if (uid != null) {
                                      if (val) {
                                        try {
                                          bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
                                          if (!serviceEnabled) throw Exception('Location services are disabled.');

                                          LocationPermission permission = await Geolocator.checkPermission();
                                          if (permission == LocationPermission.denied) {
                                            permission = await Geolocator.requestPermission();
                                            if (permission == LocationPermission.denied) {
                                              throw Exception('Location permissions are denied');
                                            }
                                          }
                                          if (permission == LocationPermission.deniedForever) {
                                            throw Exception('Location permissions are permanently denied.');
                                          }

                                          Position position = await Geolocator.getCurrentPosition();
                                          final geoFirePoint = GeoFirePoint(GeoPoint(position.latitude, position.longitude));

                                          Map<String, dynamic> addressMap = {};
                                          try {
                                            List<Placemark> placemarks = await Geocoding().placemarkFromCoordinates(position.latitude, position.longitude);
                                            if (placemarks.isNotEmpty) {
                                              Placemark place = placemarks[0];
                                              addressMap = {
                                                'full': '${place.street ?? ''}, ${place.subLocality ?? ''}, ${place.locality ?? ''}, ${place.administrativeArea ?? ''} ${place.postalCode ?? ''}'.replaceAll(RegExp(r',\s*,'), ',').trim(),
                                                'city': place.locality ?? '',
                                                'state': place.administrativeArea ?? '',
                                                'pincode': place.postalCode ?? '',
                                              };
                                              if (addressMap['full'].startsWith(',')) {
                                                addressMap['full'] = addressMap['full'].substring(1).trim();
                                              }
                                            }
                                          } catch (e) {
                                            debugPrint('Reverse geocoding failed: $e');
                                          }

                                          await FirebaseFirestore.instance.collection('users').doc(uid).update({
                                            'isActive': val,
                                            'location': geoFirePoint.data,
                                            if (addressMap.isNotEmpty) 'address': addressMap,
                                          });
                                        } catch (e) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text('Failed to get location: $e. Cannot activate.')),
                                            );
                                          }
                                        }
                                      } else {
                                        FirebaseFirestore.instance.collection('users').doc(uid).update({'isActive': val});
                                      }
                                    }
                                  },
                                  activeColor: Colors.greenAccent,
                                ),
                              ),
                            ),
                            ],
                          );
                        },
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

  Widget _buildSectionHeader(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_tealPrimary, _tealAccent],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        SizedBox(width: 10),
        Text(
          title,
          style: GoogleFonts.manrope(
            color: _textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  Widget _buildStatMiniCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderLight, width: 1),
        boxShadow: [
          BoxShadow(
            color: _shadowColor,
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: color.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          SizedBox(height: 10),
          Text(
            value,
            style: GoogleFonts.manrope(
              color: _textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          SizedBox(height: 2),
          Text(
            title,
            style: GoogleFonts.manrope(
              color: _textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconBgColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        splashColor: _tealPrimary.withValues(alpha: 0.06),
        highlightColor: _tealPrimary.withValues(alpha: 0.03),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _cardWhite,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _borderLight, width: 1),
            boxShadow: [
              BoxShadow(
                color: _shadowColor,
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: iconColor.withValues(alpha: 0.03),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: iconColor, size: 24),
                  ),
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: _surfaceGrey,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: _textMuted.withValues(alpha: 0.5),
                      size: 12,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.manrope(
                      color: _textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.1,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: GoogleFonts.manrope(
                      color: _textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Helpers ──
  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  String _getGreeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good Morning 👋';
    if (h < 17) return 'Good Afternoon 👋';
    return 'Good Evening 👋';
  }

  String _getCurrentDate() {
    final now = DateTime.now();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[now.month - 1]} ${now.day}';
  }

  String _getCurrentTime() {
    final now = DateTime.now();
    final hour = now.hour > 12 ? now.hour - 12 : now.hour;
    final period = now.hour >= 12 ? 'PM' : 'AM';
    return '${hour == 0 ? 12 : hour}:${now.minute.toString().padLeft(2, '0')} $period';
  }
}
