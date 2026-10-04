import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';
import '../providers/auth_provider.dart' as local_auth;
import 'chat_screen.dart';
import 'registration_screen.dart';
import 'appointment_details_screen.dart';

class YourAppointmentsScreen extends StatefulWidget {
  const YourAppointmentsScreen({super.key});

  @override
  State<YourAppointmentsScreen> createState() => _YourAppointmentsScreenState();
}

class _YourAppointmentsScreenState extends State<YourAppointmentsScreen> {
  // Patient Lavender Palette (matches PatientDashboard and PatientProfile)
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

  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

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

  String _ensureString(dynamic value) {
    if (value == null) return '';
    if (value is String) return value;
    if (value is List) return value.join(', ');
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<local_auth.AuthProvider>(context);
    final user = auth.currentUser;

    if (user == null) {
      return Scaffold(
        backgroundColor: _lavenderBg,
        body: const Center(
          child: CircularProgressIndicator(color: _lavenderDeep),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _lavenderBg,
      body: Column(
        children: [
          // ── Header ───────────────────────────────────────────────
          _buildHeader(context),

          // ── Body with Stream ────────────────────────────────────
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('appointments')
                  .where('patientId', isEqualTo: user.uid)
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _buildErrorState(snapshot.error.toString());
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _buildLoadingState();
                }

                final allDocs = snapshot.data?.docs ?? [];

                // Search filtering logic
                final filteredDocs = allDocs.where((doc) {
                  if (_searchQuery.isEmpty) return true;

                  final data = doc.data() as Map<String, dynamic>;
                  final query = _searchQuery.toLowerCase();
                  final docName =
                      _ensureString(data['doctorName']).toLowerCase();
                  final hospName =
                      _ensureString(data['hospitalName']).toLowerCase();
                  final symptoms =
                      _ensureString(data['patientSymptoms']).toLowerCase();
                  final remedy =
                      _ensureString(data['ai_remedy']).toLowerCase();

                  return docName.contains(query) ||
                      hospName.contains(query) ||
                      symptoms.contains(query) ||
                      remedy.contains(query);
                }).toList();

                return RefreshIndicator(
                  color: _lavenderDeep,
                  backgroundColor: _white,
                  onRefresh: () async {
                    setState(() {});
                  },
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    slivers: [
                      // ── Search Bar Only ────────────────────────────
                      SliverToBoxAdapter(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 900),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                              child: _buildSearchBar(),
                            ),
                          ),
                        ),
                      ),

                      // ── Appointments List or Empty ─────────────────
                      if (filteredDocs.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 900),
                              child: _buildEmptyState(
                                isSearching: allDocs.isNotEmpty &&
                                    _searchQuery.isNotEmpty,
                              ),
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final doc = filteredDocs[index];
                                final appt =
                                    doc.data() as Map<String, dynamic>;
                                final docId = doc.id;

                                return Center(
                                  child: ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 900),
                                    child: Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 16),
                                      child: _buildAppointmentCard(
                                          context, appt, docId),
                                    ),
                                  ),
                                );
                              },
                              childCount: filteredDocs.length,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── HEADER ────────────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildHeader(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final canPop = Navigator.canPop(context);

    return Container(
      padding: EdgeInsets.only(
        top: topPadding + 14,
        bottom: 20,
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
            color: const Color(0xFF4A2E8F).withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          if (canPop) ...[
            InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(12),
              child: Container(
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
                  Icons.arrow_back_ios_new_rounded,
                  color: _white,
                  size: 18,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ] else ...[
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
                Icons.event_available_rounded,
                color: _white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Appointments',
                  style: GoogleFonts.manrope(
                    color: _white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Track consultations, prescription & tokens',
                  style: GoogleFonts.manrope(
                    color: _white.withValues(alpha: 0.8),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── SEARCH BAR ────────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _cardBorder),
        boxShadow: [
          BoxShadow(
            color: _lavenderDeep.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (val) {
          setState(() {
            _searchQuery = val.trim();
          });
        },
        style: GoogleFonts.manrope(
          color: _textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: 'Search doctor, clinic, symptoms...',
          hintStyle: GoogleFonts.manrope(
            color: _textTertiary,
            fontSize: 13,
            fontWeight: FontWeight.w400,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: _lavenderMid,
            size: 20,
          ),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear_rounded,
                      color: _textTertiary, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── APPOINTMENT CARD ──────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildAppointmentCard(
    BuildContext context,
    Map<String, dynamic> appt,
    String appointmentId,
  ) {
    final String? timeStr = appt['time']?.toString();
    final DateTime time = timeStr != null && timeStr.isNotEmpty
        ? DateTime.parse(timeStr)
        : DateTime.now();
    final String? endTimeStr = appt['endTime']?.toString();
    final DateTime? endTime = endTimeStr != null && endTimeStr.isNotEmpty
        ? DateTime.parse(endTimeStr)
        : null;

    final auth = Provider.of<local_auth.AuthProvider>(context, listen: false);
    final String status = appt['status']?.toString() ?? 'pending';
    final bool isInReview = status == 'awaiting_review' || status == 'review';
    final priority = _ensureString(appt['priority']);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _softCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header Row: Calendar Date Block + Doctor Info ──
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Date Block
                Container(
                  width: 58,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _lavenderPale,
                    borderRadius: BorderRadius.circular(16),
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
                          fontWeight: FontWeight.w800,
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
                      const SizedBox(height: 1),
                      Text(
                        DateFormat('EEE').format(time).toUpperCase(),
                        style: GoogleFonts.manrope(
                          color: _textTertiary,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),

                // Doctor Name, Hospital, Time, Priority
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              'Dr. ${_ensureString(appt['doctorName']).isNotEmpty ? _ensureString(appt['doctorName']) : 'Doctor'}',
                              style: GoogleFonts.manrope(
                                color: _textPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                letterSpacing: -0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (priority.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            _buildPriorityBadge(priority),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: _textTertiary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _ensureString(appt['hospitalName']).isNotEmpty
                                  ? _ensureString(appt['hospitalName'])
                                  : 'General Hospital',
                              style: GoogleFonts.manrope(
                                color: _textTertiary,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 14,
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
                                fontWeight: FontWeight.w700,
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

          // ── Symptoms / Notes Preview ─────────────────────────
          if (_ensureString(appt['patientSymptoms']).isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _lavenderPale.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: _lavenderLight.withValues(alpha: 0.5), width: 1),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.healing_outlined,
                    size: 14,
                    color: _lavenderMid,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Symptoms: ${_ensureString(appt['patientSymptoms'])}',
                      style: GoogleFonts.manrope(
                        color: _textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // ── Under Doctor Review Notice ───────────────────────
          if (isInReview) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3D6),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _warningAmber.withValues(alpha: 0.4),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.hourglass_top_rounded,
                    size: 14,
                    color: _warningAmber,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Your appointment is under doctor review',
                      style: GoogleFonts.manrope(
                        color: const Color(0xFF8A5800),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),
          const Divider(color: _lavenderPale, height: 1),
          const SizedBox(height: 12),

          // ── Action Buttons Row: [DETAILS, CHAT, STATUS] ───────
          Row(
            children: [
              // 1. Details Button
              Expanded(
                child: Container(
                  height: 38,
                  decoration: BoxDecoration(
                    color: _white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _lavenderLight, width: 1),
                  ),
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AppointmentDetailsScreen(
                            appt: appt,
                            appointmentId: appointmentId,
                          ),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: _lavenderDeep,
                          size: 15,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'DETAILS',
                          style: GoogleFonts.manrope(
                            color: _lavenderDeep,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // 2. Chat Button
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
                            otherUserId:
                                _ensureString(appt['doctorId']).isNotEmpty
                                    ? _ensureString(appt['doctorId'])
                                    : '',
                            otherUserName:
                                _ensureString(appt['doctorName']).isNotEmpty
                                    ? _ensureString(appt['doctorName'])
                                    : 'Doctor',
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
                          size: 15,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'CHAT',
                          style: GoogleFonts.manrope(
                            color: _lavenderDeep,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // 3. Status Badge
              Expanded(
                child: _buildStatusBadge(status),
              ),
            ],
          ),
        ],
      ),
    );
  }



  // ══════════════════════════════════════════════════════════════════════
  // ── STATUS BADGE ──────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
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
        color = _lavenderDeep;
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
          const SizedBox(width: 5),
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

  // ══════════════════════════════════════════════════════════════════════
  // ── PRIORITY BADGE ────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildPriorityBadge(String priority) {
    Color color = _successGreen;
    Color bg = const Color(0xFFE8F5E9);
    final pLower = priority.toLowerCase();

    if (pLower.contains('red') ||
        pLower.contains('emergency') ||
        pLower.contains('high')) {
      color = _errorRed;
      bg = const Color(0xFFFFEBEE);
    } else if (pLower.contains('yellow') || pLower.contains('medium')) {
      color = _warningAmber;
      bg = const Color(0xFFFFF8E1);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        priority.toUpperCase(),
        style: GoogleFonts.manrope(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );
  }



  // ══════════════════════════════════════════════════════════════════════
  // ── EMPTY STATE ───────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildEmptyState({required bool isSearching}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: _lavenderPale,
                shape: BoxShape.circle,
                border: Border.all(color: _lavenderLight, width: 2),
              ),
              child: Icon(
                isSearching
                    ? Icons.search_off_rounded
                    : Icons.calendar_month_rounded,
                color: _lavenderDeep,
                size: 38,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isSearching
                  ? 'No matching appointments'
                  : 'No appointments scheduled yet',
              style: GoogleFonts.manrope(
                color: _textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              isSearching
                  ? 'No appointments found matching "$_searchQuery". Try searching a different keyword.'
                  : 'Book a consultation with our verified doctors or visit a clinic with real-time AI triage.',
              style: GoogleFonts.manrope(
                color: _textTertiary,
                fontSize: 13,
                height: 1.45,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (isSearching)
              OutlinedButton.icon(
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _searchQuery = '';
                  });
                },
                icon: const Icon(Icons.clear_rounded,
                    color: _lavenderDeep, size: 18),
                label: Text(
                  'Clear Search',
                  style: GoogleFonts.manrope(
                    color: _lavenderDeep,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: _lavenderDeep),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              )
            else
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const RegistrationScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.add_rounded, color: _white, size: 18),
                label: Text(
                  'Book Appointment Now',
                  style: GoogleFonts.manrope(
                    color: _white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _lavenderDeep,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── ERROR STATE ───────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: _softCard(borderColor: _errorRed.withValues(alpha: 0.3)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: _errorRed.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  color: _errorRed,
                  size: 26,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Failed to load appointments',
                style: GoogleFonts.manrope(
                  color: _errorRed,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                error,
                style: GoogleFonts.manrope(
                  color: _textSecondary,
                  fontSize: 12,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => setState(() {}),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _lavenderDeep,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Retry',
                  style: GoogleFonts.manrope(color: _white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── LOADING SHIMMER STATE ─────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildLoadingState() {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: 4,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Shimmer.fromColors(
            baseColor: _lavenderPale,
            highlightColor: _white,
            child: Container(
              height: 140,
              decoration: BoxDecoration(
                color: _white,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        );
      },
    );
  }
}
