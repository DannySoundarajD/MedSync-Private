import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/health_provider.dart';
import 'package:intl/intl.dart';

class DoctorSlotRequestsScreen extends StatelessWidget {
  const DoctorSlotRequestsScreen({super.key});

  // ── Shared Clinical Palette ──────────────────────────────────────
  static const Color _primaryBlue = Color(0xFF1565C0);
  static const Color _accentBlue = Color(0xFF1976D2);
  static const Color _deepSurface = Color(0xFFF0F6FF);
  static const Color _cardSurface = Color(0xFFFFFFFF);
  static const Color _textPrimary = Color(0xFF0D2137);
  static const Color _textMuted = Color(0xFF3D5A73);
  static const Color _successGreen = Color(0xFF2E7D32);
  static const Color _emergencyRed = Color(0xFFC62828);
  static const Color _dividerColor = Color(0xFFBBD6F5);

  @override
  Widget build(BuildContext context) {
    final health = Provider.of<HealthProvider>(context);
    final auth = Provider.of<AuthProvider>(context);
    final doctorId = auth.currentUser?.uid;

    if (doctorId == null) {
      return Scaffold(
        backgroundColor: _deepSurface,
        body: const Center(child: Text('Please login first')),
      );
    }

    return Scaffold(
      backgroundColor: _deepSurface,
      body: Column(
        children: [
          // ── Header ──────────────────────────────────────────────
          Builder(builder: (context) {
            final topPadding = MediaQuery.of(context).padding.top;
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
                  colors: [Color(0xFF0A3880), Color(0xFF1565C0), Color(0xFF1E88E5)],
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0D47A1).withValues(alpha: 0.32),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                    spreadRadius: -2,
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Icon badge
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.calendar_month_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  // Title + subtitle
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Slot Requests',
                          style: GoogleFonts.manrope(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Review incoming appointment requests',
                          style: GoogleFonts.manrope(
                            color: Colors.white.withValues(alpha: 0.75),
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          // ── Body ─────────────────────────────────────────────────
          Expanded(child: _buildBody(context, health, doctorId)),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    HealthProvider health,
    String doctorId,
  ) {
    return StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('slots')
            .where('doctorId', isEqualTo: doctorId)
            .where('assignmentStatus', isEqualTo: 'pending_doctor')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: _accentBlue,
                strokeWidth: 2.5,
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: _primaryBlue.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.calendar_today_rounded,
                      size: 48,
                      color: _textMuted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No pending slot requests',
                    style: GoogleFonts.manrope(
                      color: _textMuted,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'New requests will appear here',
                    style: GoogleFonts.manrope(color: _textMuted, fontSize: 13),
                  ),
                ],
              ),
            );
          }

          final docs = snapshot.data!.docs;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: ListView.builder(
                padding: const EdgeInsets.only(top: 16, left: 16, right: 16, bottom: 120),
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                itemCount: docs.length,
                itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final slotId = docs[index].id;
              final dateTime = DateTime.parse(data['dateTime']);
              final hospitalId = data['hospitalName'] ?? data['hospitalId'] ?? 'Unknown Hospital';
              final slotType = data['slotType'] ?? 'OPD';
              final totalSlots = data['totalSlots'] ?? data['maxSlots'] ?? data['capacity'] ?? '--';

              // Build time range string
              final startTime = DateFormat('h:mm a').format(dateTime);
              final endTimeRaw = data['endTime'] ?? data['endDateTime'];
              String endTime = '';
              if (endTimeRaw != null) {
                try {
                  endTime = DateFormat('h:mm a').format(DateTime.parse(endTimeRaw.toString()));
                } catch (_) {}
              }
              final timeRange = endTime.isNotEmpty ? '$startTime – $endTime' : startTime;

              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: _cardSurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _primaryBlue.withValues(alpha: 0.1),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _primaryBlue.withValues(alpha: 0.06),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ── Top Section: Date Chip + Info ──
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Date chip on the left
                          Container(
                            width: 70,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [_primaryBlue, _accentBlue],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: _primaryBlue.withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  DateFormat('MMM').format(dateTime).toUpperCase(),
                                  style: GoogleFonts.manrope(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                Text(
                                  DateFormat('dd').format(dateTime),
                                  style: GoogleFonts.manrope(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    height: 1.1,
                                  ),
                                ),
                                Text(
                                  DateFormat('EEE').format(dateTime),
                                  style: GoogleFonts.manrope(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          // Content on the right
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // ── Top: Hospital Name ──
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        hospitalId,
                                        style: GoogleFonts.manrope(
                                          color: _textPrimary,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: _primaryBlue.withValues(alpha: 0.08),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        slotType,
                                        style: GoogleFonts.manrope(
                                          color: _primaryBlue,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                
                                // ── Timing ──
                                Row(
                                  children: [
                                    Icon(Icons.schedule_rounded, color: _primaryBlue, size: 16),
                                    const SizedBox(width: 8),
                                    Text(
                                      timeRange,
                                      style: GoogleFonts.manrope(
                                        color: _textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                
                                // ── Total Slots ──
                                Row(
                                  children: [
                                    Icon(Icons.people_alt_rounded, color: _primaryBlue, size: 16),
                                    const SizedBox(width: 8),
                                    Text(
                                      '$totalSlots slots created',
                                      style: GoogleFonts.manrope(
                                        color: _textMuted,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      
                      // ── Full-Width Divider ──
                      Divider(color: _dividerColor.withValues(alpha: 0.5), height: 1),
                      const SizedBox(height: 12),
                      
                      // ── Action Buttons ──
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          GestureDetector(
                            onTap: () => health.rejectSlot(slotId),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: _emergencyRed.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: _emergencyRed.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Text(
                                'Reject',
                                style: GoogleFonts.manrope(
                                  color: _emergencyRed,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          GestureDetector(
                            onTap: () => health.approveSlot(slotId),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: _successGreen,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Approve',
                                style: GoogleFonts.manrope(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          ),
          );
        },
      );
  }
}
