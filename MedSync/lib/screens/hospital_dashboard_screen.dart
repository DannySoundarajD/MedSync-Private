import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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
      body: RefreshIndicator(
        color: _tealPrimary,
        onRefresh: () async => setState(() {}),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context, hospital),

              Center(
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
                        const SizedBox(height: 16),

                        LayoutBuilder(
                          builder: (context, constraints) {
                            int crossAxisCount = constraints.maxWidth > 800
                                ? 4
                                : 2;
                            return GridView.count(
                              crossAxisCount: crossAxisCount,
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

                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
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
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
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
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$count Records Awaiting Doctor Review',
                        style: const TextStyle(
                          color: Colors.orangeAccent,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Tap to view Compliance Status',
                        style: TextStyle(color: _textMuted, fontSize: 11),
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
        children: [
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
          Positioned(
            bottom: -20,
            left: -20,
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.03),
              ),
            ),
          ),

          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                              Text(
                                'HealthHub',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                          _buildHeaderStatusBadge(),
                        ],
                      ),

                      const SizedBox(height: 24),

                      Row(
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.1),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                _getInitials(hospital?.name ?? 'HA'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _getGreeting(),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  hospital?.name ?? 'Hospital Admin',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'CONTROL PANEL',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.8,
                                      ),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 22),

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
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildHeaderQuickStat(
                              Icons.today_rounded,
                              'Today',
                              _getCurrentDate(),
                            ),
                            Container(
                              width: 1,
                              height: 28,
                              color: Colors.white.withValues(alpha: 0.15),
                            ),
                            _buildHeaderQuickStat(
                              Icons.access_time_rounded,
                              'Time',
                              _getCurrentTime(),
                            ),
                            Container(
                              width: 1,
                              height: 28,
                              color: Colors.white.withValues(alpha: 0.15),
                            ),
                            _buildHeaderQuickStat(
                              Icons.verified_rounded,
                              'Status',
                              'Active',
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
        ],
      ),
    );
  }

  Widget _buildHeaderStatusBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: _tealAccent,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: _tealAccent.withValues(alpha: 0.6),
                  blurRadius: 6,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'ONLINE',
            style: TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderQuickStat(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, color: Colors.white.withValues(alpha: 0.7), size: 16),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ],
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
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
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
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              color: _textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(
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
                    style: const TextStyle(
                      color: _textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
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
