import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/auth_provider.dart' as local_auth;
import '../providers/health_provider.dart';
import '../models/user_model.dart';
import '../models/hospital_model.dart';
import '../services/chat_service.dart';
import 'chat_screen.dart';
import 'slot_booking_screen.dart';
import 'ai_chat_screen.dart';

class DoctorListScreen extends StatefulWidget {
  final bool isBookingMode;
  final String? suggestedSpecialization;

  const DoctorListScreen({
    super.key,
    this.isBookingMode = false,
    this.suggestedSpecialization,
  });

  @override
  State<DoctorListScreen> createState() => _DoctorListScreenState();
}

class _DoctorListScreenState extends State<DoctorListScreen> {
  // Patient Lavender Palette (matches PatientDashboard and PatientProfile)
  static const Color _lavenderDeep = Color(0xFF5B3FA0);
  static const Color _lavenderMid = Color(0xFF7355B8);
  static const Color _lavenderPale = Color(0xFFEDE8F7);
  static const Color _lavenderBg = Color(0xFFF3F0FA);
  static const Color _white = Colors.white;
  static const Color _textPrimary = Color(0xFF1E1640);
  static const Color _textSecondary = Color(0xFF4A3D6E);
  static const Color _textTertiary = Color(0xFF8D80AC);
  static const Color _cardBorder = Color(0xFFDDD5F0);
  static const Color _successGreen = Color(0xFF2EA66A);
  static const Color _errorRed = Color(0xFFC44D4D);

  String _searchName = '';
  String? _selectedHospital;
  DateTime? _selectedDate;

  final TextEditingController _searchController = TextEditingController();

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
    final chatService = ChatService();
    final auth = Provider.of<local_auth.AuthProvider>(context);
    final health = Provider.of<HealthProvider>(context);
    final currentUser = auth.currentUser;

    return Scaffold(
      backgroundColor: _lavenderBg,
      body: Column(
        children: [
          // ── Static Header ───────────────────────────────────────
          _buildHeader(context),

          // ── Search & Filter Bar ─────────────────────────────────
          _buildFilterBar(health),

          // ── Doctors List Content ────────────────────────────────
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: chatService.getDoctors(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: _lavenderDeep,
                          strokeWidth: 2.5,
                        ),
                      );
                    }
                    var doctors = snapshot.data ?? [];

                    // AI Suggestion Filter
                    if (widget.suggestedSpecialization != null &&
                        widget.isBookingMode) {
                      final suggested = widget.suggestedSpecialization!
                          .toLowerCase();
                      doctors = doctors.where((d) {
                        final spec = (d['specialization'] as String? ?? '')
                            .toLowerCase();
                        return _matchesSpecialization(spec, suggested);
                      }).toList();
                    }

                    // UI Filters
                    if (_searchName.isNotEmpty) {
                      doctors = doctors
                          .where(
                            (d) => (d['name'] ?? '').toLowerCase().contains(
                              _searchName.toLowerCase(),
                            ) ||
                            (d['specialization'] ?? '').toLowerCase().contains(
                              _searchName.toLowerCase(),
                            ),
                          )
                          .toList();
                    }

                    if (_selectedHospital != null) {
                      doctors = doctors.where((d) {
                        final affiliated =
                            d['affiliatedHospitals'] as List? ?? [];
                        return affiliated.contains(_selectedHospital);
                      }).toList();
                    }

                    if (widget.isBookingMode) {
                      // When coming from AI triage with a suggested spec,
                      // show ALL matching doctors (slot info shown but not required)
                      if (widget.suggestedSpecialization != null) {
                        return FutureBuilder<QuerySnapshot>(
                          future: FirebaseFirestore.instance
                              .collection('slots')
                              .where('assignmentStatus', isEqualTo: 'approved')
                              .get(),
                          builder: (context, slotSnapshot) {
                            final Map<String, int> slotCounts = {};
                            final Map<String, QueryDocumentSnapshot>
                                firstSlotForDoctor = {};
                            final now = DateTime.now();
                            if (slotSnapshot.hasData) {
                              for (var doc in slotSnapshot.data?.docs ?? []) {
                                try {
                                  final data = doc.data() as Map<String, dynamic>;
                                  final String endStr = data['endTime'] ?? data['dateTime'];
                                  final endDt = DateTime.parse(endStr);
                                  if (endDt.isBefore(now)) continue;
                                } catch (_) {}
                                final dId = doc.get('doctorId');
                                slotCounts[dId] = (slotCounts[dId] ?? 0) + 1;
                                firstSlotForDoctor.putIfAbsent(
                                    dId, () => doc);
                              }
                            }
                            // Show ALL matched doctors; slot info is decorative
                            return _buildDoctorList(
                              doctors,
                              currentUser,
                              slotCounts: slotCounts,
                              firstSlots: firstSlotForDoctor,
                            );
                          },
                        );
                      }
                      // If date is selected, filter by that specific date
                      else if (_selectedDate != null) {
                        return FutureBuilder<QuerySnapshot>(
                          future: FirebaseFirestore.instance
                              .collection('slots')
                              .where(
                                'dateTime',
                                isGreaterThanOrEqualTo: DateTime(
                                  _selectedDate!.year,
                                  _selectedDate!.month,
                                  _selectedDate!.day,
                                ).toIso8601String(),
                              )
                              .where(
                                'dateTime',
                                isLessThanOrEqualTo: DateTime(
                                  _selectedDate!.year,
                                  _selectedDate!.month,
                                  _selectedDate!.day,
                                  23,
                                  59,
                                  59,
                                ).toIso8601String(),
                              )
                              .get(),
                          builder: (context, slotSnapshot) {
                            if (slotSnapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(
                                  color: _lavenderDeep,
                                  strokeWidth: 2.5,
                                ),
                              );
                            }

                            final Map<String, int> slotCounts = {};
                            final Map<String, QueryDocumentSnapshot>
                                firstSlotForDoctor = {};
                            final now = DateTime.now();
                            for (var doc in slotSnapshot.data?.docs ?? []) {
                              if (doc.get('assignmentStatus') == 'approved') {
                                try {
                                  final data = doc.data() as Map<String, dynamic>;
                                  final String endStr = data['endTime'] ?? data['dateTime'];
                                  final endDt = DateTime.parse(endStr);
                                  if (endDt.isBefore(now)) continue;
                                } catch (_) {}
                                final dId = doc.get('doctorId');
                                slotCounts[dId] = (slotCounts[dId] ?? 0) + 1;
                                firstSlotForDoctor.putIfAbsent(dId, () => doc);
                              }
                            }

                            final filteredDoctors = doctors
                                .where(
                                  (d) => slotCounts.containsKey(
                                    d['uid'] ?? d['id'],
                                  ),
                                )
                                .toList();
                            return _buildDoctorList(
                              filteredDoctors,
                              currentUser,
                              slotCounts: slotCounts,
                              firstSlots: firstSlotForDoctor,
                            );
                          },
                        );
                      }
                      // If no date selected, filter by ANY future approved slot
                      else {
                        return FutureBuilder<QuerySnapshot>(
                          future: FirebaseFirestore.instance
                              .collection('slots')
                              .where('assignmentStatus', isEqualTo: 'approved')
                              .get(),
                          builder: (context, slotSnapshot) {
                            if (slotSnapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(
                                  color: _lavenderDeep,
                                  strokeWidth: 2.5,
                                ),
                              );
                            }

                            final Map<String, int> slotCounts = {};
                            final Map<String, QueryDocumentSnapshot>
                                firstSlotForDoctor = {};
                            final now = DateTime.now();
                            for (var doc in slotSnapshot.data?.docs ?? []) {
                              try {
                                final data = doc.data() as Map<String, dynamic>;
                                final String endStr = data['endTime'] ?? data['dateTime'];
                                final endDt = DateTime.parse(endStr);
                                if (endDt.isBefore(now)) continue;
                              } catch (_) {}
                              final dId = doc.get('doctorId');
                              slotCounts[dId] = (slotCounts[dId] ?? 0) + 1;
                              firstSlotForDoctor.putIfAbsent(dId, () => doc);
                            }

                            final filteredDoctors = doctors
                                .where(
                                  (d) => slotCounts.containsKey(
                                    d['uid'] ?? d['id'],
                                  ),
                                )
                                .toList();
                            return _buildDoctorList(
                              filteredDoctors,
                              currentUser,
                              slotCounts: slotCounts,
                              firstSlots: firstSlotForDoctor,
                            );
                          },
                        );
                      }
                    }

                    return _buildDoctorList(doctors, currentUser);
                  },
                ),
              ),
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
                Icons.medical_services_rounded,
                color: _white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.isBookingMode ? 'Book Specialist' : 'Doctors & Specialists',
                  style: GoogleFonts.manrope(
                    color: _white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.isBookingMode && widget.suggestedSpecialization != null
                      ? 'AI recommended: ${widget.suggestedSpecialization}'
                      : widget.isBookingMode
                          ? 'Select a certified doctor for consultation'
                          : 'Connect and chat with verified physicians',
                  style: GoogleFonts.manrope(
                    color: _white.withValues(alpha: 0.85),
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
  // ── FILTER BAR ────────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildFilterBar(HealthProvider health) {
    final hasActiveFilter =
        _selectedHospital != null ||
        _selectedDate != null ||
        _searchName.isNotEmpty;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Column(
            children: [
              // Search Input
              Container(
                decoration: BoxDecoration(
                  color: _white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _cardBorder),
                  boxShadow: [
                    BoxShadow(
                      color: _lavenderDeep.withValues(alpha: 0.05),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchName = val),
                  style: GoogleFonts.manrope(
                    color: _textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search by doctor or specialization...',
                    hintStyle: GoogleFonts.manrope(
                      color: _textTertiary,
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: _lavenderDeep,
                      size: 22,
                    ),
                    suffixIcon: _searchName.isNotEmpty
                        ? IconButton(
                            icon: const Icon(
                              Icons.cancel_rounded,
                              color: _textTertiary,
                              size: 18,
                            ),
                            onPressed: () {
                              setState(() {
                                _searchName = '';
                                _searchController.clear();
                              });
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: _white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    _buildFilterChip(
                      label: _selectedHospital != null
                          ? 'Hospital Selected'
                          : 'All Hospitals',
                      icon: Icons.local_hospital_rounded,
                      isActive: _selectedHospital != null,
                      onTap: () => _showHospitalPicker(health),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      label: _selectedDate == null
                          ? 'All Dates'
                          : DateFormat('MMM d').format(_selectedDate!),
                      icon: Icons.calendar_today_rounded,
                      isActive: _selectedDate != null,
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate ?? DateTime.now(),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 30)),
                          builder: (context, child) {
                            return Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.light(
                                  primary: _lavenderDeep,
                                  onPrimary: Colors.white,
                                  onSurface: _textPrimary,
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (date != null) setState(() => _selectedDate = date);
                      },
                    ),
                    if (hasActiveFilter) ...[
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () {
                          setState(() {
                            _searchName = '';
                            _searchController.clear();
                            _selectedHospital = null;
                            _selectedDate = null;
                          });
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _errorRed.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _errorRed.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.refresh_rounded,
                                size: 14,
                                color: _errorRed,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Reset',
                                style: GoogleFonts.manrope(
                                  color: _errorRed,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? _lavenderDeep : _white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive ? _lavenderDeep : _cardBorder,
              width: 1,
            ),
            boxShadow: [
              if (isActive)
                BoxShadow(
                  color: _lavenderDeep.withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                )
              else
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15,
                color: isActive ? _white : _lavenderDeep,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.manrope(
                  color: isActive ? _white : _textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── DOCTORS LIST ──────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildDoctorList(
    List<Map<String, dynamic>> doctors,
    MedSyncUser? currentUser, {
    Map<String, int>? slotCounts,
    Map<String, QueryDocumentSnapshot>? firstSlots,
  }) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
      children: [
        if (!widget.isBookingMode) ...[
          _buildAICard(context),
          const SizedBox(height: 24),
        ],

        // AI Triage Recommendation Banner
        if (widget.isBookingMode && widget.suggestedSpecialization != null) ...[
          _buildTriageRecommendationBanner(widget.suggestedSpecialization!),
          const SizedBox(height: 16),
        ],

        _buildSectionHeader(
          widget.isBookingMode
              ? 'Select a Doctor to Book'
              : 'Available Doctors',
          count: '${doctors.length}',
        ),
        const SizedBox(height: 14),

        if (doctors.isEmpty)
          _buildEmptyState()
        else
          ...doctors.map((doctor) {
            final doctorId = doctor['uid'] ?? doctor['id'];
            final count = slotCounts?[doctorId] ?? 0;
            final firstSlot = firstSlots?[doctorId];
            return _buildDoctorTile(
              context,
              doctor,
              currentUser,
              slotCount: count,
              quickBookSlot: firstSlot,
            );
          }),
      ],
    );
  }

  Widget _buildSectionHeader(String title, {String? count}) {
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
          style: GoogleFonts.manrope(
            color: _textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 17,
            letterSpacing: -0.2,
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: _lavenderPale,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              count,
              style: GoogleFonts.manrope(
                color: _lavenderDeep,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── AI TRIAGE RECOMMENDATION BANNER ──────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildTriageRecommendationBanner(String specialization) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF2D1B6B),
            Color(0xFF4A2E8F),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4A2E8F).withValues(alpha: 0.30),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: _white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.psychology_rounded,
              color: _white,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF7EFFD4).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: const Color(0xFF7EFFD4).withValues(alpha: 0.4),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        'AI TRIAGE',
                        style: GoogleFonts.manrope(
                          color: const Color(0xFF7EFFD4),
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Recommendation',
                        style: GoogleFonts.manrope(
                          color: _white.withValues(alpha: 0.75),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  'Based on your symptoms, see a',
                  style: GoogleFonts.manrope(
                    color: _white.withValues(alpha: 0.75),
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  specialization,
                  style: GoogleFonts.manrope(
                    color: _white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _white.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.recommend_rounded,
              color: _white,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── AI ASSISTANT CARD ─────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildAICard(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AIChatScreen()),
        ),
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF4A2E8F),
                Color(0xFF6B48B9),
                Color(0xFF8568C9),
              ],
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
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: _white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.psychology_rounded,
                  color: _white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'AI Medical Assistant',
                            style: GoogleFonts.manrope(
                              color: _white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '24/7',
                            style: GoogleFonts.manrope(
                              color: _white,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Instant triage & AI-powered healthcare guidance',
                      style: GoogleFonts.manrope(
                        color: _white.withValues(alpha: 0.75),
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 34,
                height: 34,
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

  // ══════════════════════════════════════════════════════════════════════
  // ── EMPTY STATE ───────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: _softCard(),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: _lavenderPale,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_search_rounded,
              color: _lavenderMid,
              size: 26,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No doctors found',
            style: GoogleFonts.manrope(
              color: _textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Try adjusting your search or clearing your active filters.',
            style: GoogleFonts.manrope(
              color: _textTertiary,
              fontSize: 13,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── DOCTOR TILE ───────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildDoctorTile(
    BuildContext context,
    Map<String, dynamic> doctor,
    MedSyncUser? currentUser, {
    int slotCount = 0,
    QueryDocumentSnapshot? quickBookSlot,
  }) {
    final String doctorName = doctor['name'] ?? 'Doctor';
    final String specialization =
        doctor['specialization'] ?? 'General Physician';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: _softCard(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            final auth = Provider.of<local_auth.AuthProvider>(
              context,
              listen: false,
            );
            final currentUser = auth.currentUser;
            if (currentUser == null) return;

            if (widget.isBookingMode) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SlotBookingScreen(
                    doctor: doctor,
                    hospitalId: _selectedHospital,
                    initialDate: _selectedDate,
                  ),
                ),
              );
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatScreen(
                    otherUserId: doctor['uid'] ?? doctor['id'],
                    otherUserName: doctorName,
                    myName: currentUser.name,
                  ),
                ),
              );
            }
          },
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Avatar
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [_lavenderMid, _lavenderDeep],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: _lavenderDeep.withValues(alpha: 0.25),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        doctorName.isNotEmpty
                            ? doctorName[0].toUpperCase()
                            : 'D',
                        style: GoogleFonts.manrope(
                          color: _white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),

                    // Doctor Details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Dr. $doctorName',
                            style: GoogleFonts.manrope(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: _textPrimary,
                              letterSpacing: -0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _lavenderPale,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              specialization,
                              style: GoogleFonts.manrope(
                                color: _lavenderDeep,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Action pill button
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _lavenderPale,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            widget.isBookingMode
                                ? Icons.calendar_month_rounded
                                : Icons.chat_bubble_outline_rounded,
                            size: 14,
                            color: _lavenderDeep,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            widget.isBookingMode ? 'Book' : 'Chat',
                            style: GoogleFonts.manrope(
                              color: _lavenderDeep,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Booking slot row
                if (widget.isBookingMode && slotCount > 0) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _successGreen.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _successGreen.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.event_available_rounded,
                              size: 15,
                              color: _successGreen,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '$slotCount Available Slot${slotCount > 1 ? 's' : ''}',
                              style: GoogleFonts.manrope(
                                color: _successGreen,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        if (quickBookSlot != null)
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () async {
                                final health = Provider.of<HealthProvider>(
                                  context,
                                  listen: false,
                                );
                                try {
                                  final slotData = quickBookSlot.data()
                                      as Map<String, dynamic>;
                                  await health.bookAppointment(
                                    slotId: quickBookSlot.id,
                                    doctorId: doctor['uid'] ?? doctor['id'],
                                    doctorName: doctor['name'],
                                    hospitalId: slotData['hospitalId'] ??
                                        _selectedHospital ??
                                        'unknown',
                                    hospitalName: slotData['hospitalName'] ??
                                        'Associated Hospital',
                                    slot: DateTime.parse(slotData['dateTime']),
                                    force: true,
                                  );
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Appointment Booked Successfully!',
                                      ),
                                      backgroundColor: _successGreen,
                                    ),
                                  );
                                  Navigator.of(
                                    context,
                                  ).popUntil((route) => route.isFirst);
                                } catch (e) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Booking Failed: $e'),
                                      backgroundColor: _errorRed,
                                    ),
                                  );
                                }
                              },
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _successGreen,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'QUICK BOOK',
                                  style: GoogleFonts.manrope(
                                    color: _white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── HOSPITAL PICKER MODAL ─────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  void _showHospitalPicker(HealthProvider health) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          decoration: const BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _cardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Filter by Hospital',
                    style: GoogleFonts.manrope(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _textPrimary,
                    ),
                  ),
                  if (_selectedHospital != null)
                    TextButton(
                      onPressed: () {
                        setState(() => _selectedHospital = null);
                        Navigator.pop(context);
                      },
                      child: Text(
                        'Clear',
                        style: GoogleFonts.manrope(
                          color: _errorRed,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: StreamBuilder<List<HospitalInfo>>(
                  stream: health.getHospitalsStream(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: CircularProgressIndicator(
                            color: _lavenderDeep,
                            strokeWidth: 2.5,
                          ),
                        ),
                      );
                    }
                    final hospitals = snapshot.data ?? [];
                    if (hospitals.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 30),
                        child: Center(
                          child: Text(
                            'No affiliated hospitals available.',
                            style: GoogleFonts.manrope(color: _textTertiary),
                          ),
                        ),
                      );
                    }
                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      itemCount: hospitals.length,
                      separatorBuilder: (_, _) =>
                          Divider(color: _lavenderPale, height: 1),
                      itemBuilder: (context, index) {
                        final h = hospitals[index];
                        final isSelected = _selectedHospital == h.id;

                        return ListTile(
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 4),
                          leading: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: isSelected ? _lavenderDeep : _lavenderPale,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.local_hospital_rounded,
                              color: isSelected ? _white : _lavenderDeep,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            h.name,
                            style: GoogleFonts.manrope(
                              fontWeight: FontWeight.w700,
                              color:
                                  isSelected ? _lavenderDeep : _textPrimary,
                              fontSize: 15,
                            ),
                          ),
                          subtitle: Text(
                            h.location,
                            style: GoogleFonts.manrope(
                              color: _textTertiary,
                              fontSize: 12,
                            ),
                          ),
                          trailing: isSelected
                              ? const Icon(
                                  Icons.check_circle_rounded,
                                  color: _lavenderDeep,
                                )
                              : null,
                          onTap: () {
                            setState(() => _selectedHospital = h.id);
                            Navigator.pop(context);
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  bool _matchesSpecialization(String docSpec, String suggestedSpec) {
    // Normalize both strings
    final doc = docSpec.toLowerCase().trim();
    final sug = suggestedSpec.toLowerCase().trim();

    // Direct substring match
    if (doc.contains(sug) || sug.contains(doc)) {
      return true;
    }

    // Word-level partial match: if any word in suggested is in docSpec
    final sugWords = sug.split(RegExp(r'[\s,/\-]+'));
    for (final word in sugWords) {
      if (word.length >= 3 && doc.contains(word)) return true;
    }

    // Comprehensive specialty synonym mappings
    final mappings = <String, List<String>>{
      // ENT
      'ent': [
        'ear nose throat',
        'otolaryngology',
        'otolaryngologist',
        'ent specialist',
        'ear nose and throat',
        'otorhinolaryngology',
      ],
      'ear nose throat': [
        'ent',
        'otolaryngology',
        'otolaryngologist',
        'ear nose and throat',
        'otorhinolaryngology',
      ],
      'otolaryngologist': ['ent', 'ear nose throat', 'otolaryngology'],
      'otolaryngology': ['ent', 'ear nose throat', 'otolaryngologist'],

      // General Practice
      'gp': [
        'general physician',
        'general medicine',
        'internal medicine',
        'physician',
        'family medicine',
        'family doctor',
      ],
      'general physician': [
        'gp',
        'general medicine',
        'internal medicine',
        'physician',
        'family medicine',
        'family doctor',
      ],
      'general medicine': ['gp', 'general physician', 'internal medicine'],
      'internal medicine': ['gp', 'general physician', 'general medicine'],

      // Cardiology
      'cardiologist': ['cardiology', 'heart specialist', 'cardiac'],
      'cardiology': ['cardiologist', 'heart specialist', 'cardiac'],

      // Dermatology
      'dermatologist': ['dermatology', 'skin specialist', 'skin doctor'],
      'dermatology': ['dermatologist', 'skin specialist', 'skin doctor'],

      // Orthopedics
      'orthopedic': [
        'orthopedics',
        'orthopaedics',
        'bone specialist',
        'bone doctor',
        'joint specialist',
      ],
      'orthopedics': ['orthopedic', 'orthopaedics', 'bone specialist'],
      'orthopaedics': ['orthopedic', 'orthopedics', 'bone specialist'],

      // Neurology
      'neurologist': ['neurology', 'brain specialist', 'nerve specialist'],
      'neurology': ['neurologist', 'brain specialist', 'nerve specialist'],

      // Pediatrics
      'pediatrician': ['pediatrics', 'child specialist', 'paediatrician', 'paediatrics'],
      'pediatrics': ['pediatrician', 'child specialist', 'paediatrics'],
      'paediatrician': ['pediatrician', 'pediatrics', 'child specialist'],

      // Gastroenterology
      'gastroenterologist': ['gastroenterology', 'stomach specialist', 'gut specialist'],
      'gastroenterology': ['gastroenterologist', 'stomach specialist'],

      // Pulmonology / Respiratory
      'pulmonologist': ['pulmonology', 'respiratory', 'lung specialist', 'chest specialist'],
      'pulmonology': ['pulmonologist', 'respiratory', 'lung specialist'],
      'respiratory': ['pulmonologist', 'pulmonology', 'lung specialist', 'chest specialist'],

      // Ophthalmology
      'ophthalmologist': ['ophthalmology', 'eye specialist', 'eye doctor'],
      'ophthalmology': ['ophthalmologist', 'eye specialist'],
      'eye specialist': ['ophthalmologist', 'ophthalmology'],

      // Dentistry
      'dentist': ['dental', 'orthodontist', 'oral', 'dentistry'],
      'dental': ['dentist', 'orthodontist', 'oral', 'dentistry'],

      // Psychiatry / Psychology
      'psychiatrist': ['psychiatry', 'mental health', 'psychologist'],
      'psychiatry': ['psychiatrist', 'mental health'],

      // Endocrinology
      'endocrinologist': ['endocrinology', 'diabetes specialist', 'thyroid specialist'],
      'endocrinology': ['endocrinologist', 'diabetes specialist'],

      // Urology
      'urologist': ['urology', 'kidney specialist'],
      'urology': ['urologist', 'kidney specialist'],

      // Gynecology
      'gynecologist': ['gynecology', 'obstetrician', 'obstetrics', 'gynaecologist', 'women health'],
      'gynecology': ['gynecologist', 'obstetrician', 'obstetrics', 'women health'],
      'gynaecologist': ['gynecologist', 'gynecology', 'obstetrician'],

      // Rheumatology
      'rheumatologist': ['rheumatology', 'arthritis specialist', 'joint specialist'],
      'rheumatology': ['rheumatologist', 'arthritis specialist'],

      // Oncology
      'oncologist': ['oncology', 'cancer specialist'],
      'oncology': ['oncologist', 'cancer specialist'],
    };

    // Check synonyms for suggested spec
    for (final entry in mappings.entries) {
      if (sug.contains(entry.key) || entry.key.contains(sug) ||
          entry.key == sug) {
        for (final synonym in entry.value) {
          if (doc.contains(synonym) || synonym.contains(doc)) return true;
        }
      }
    }

    // Also check if docSpec matches any synonym of suggestedSpec
    for (final entry in mappings.entries) {
      if (doc.contains(entry.key) || entry.key.contains(doc)) {
        for (final synonym in entry.value) {
          if (sug.contains(synonym) || synonym.contains(sug)) return true;
        }
      }
    }

    return false;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
