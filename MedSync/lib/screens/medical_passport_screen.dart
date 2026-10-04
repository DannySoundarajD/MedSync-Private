import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';
import '../providers/auth_provider.dart' as local_auth;

class MedicalPassportScreen extends StatelessWidget {
  const MedicalPassportScreen({super.key});

  // Patient Lavender Palette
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

  Future<Map<String, dynamic>?> _fetchLatestRecord(String? uid) async {
    if (uid == null) return null;

    final snapshot = await FirebaseFirestore.instance
        .collection('medical_records')
        .where('patientId', isEqualTo: uid)
        .get();

    if (snapshot.docs.isEmpty) return null;

    final docs = snapshot.docs.toList();
    // Sort in Dart to avoid needing a composite index
    docs.sort((a, b) {
      final aTime = (a.data()['createdAt'] as Timestamp?)?.toDate() ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bTime = (b.data()['createdAt'] as Timestamp?)?.toDate() ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });

    return docs.first.data();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<local_auth.AuthProvider>(context, listen: false);
    final user = auth.currentUser;

    return Scaffold(
      backgroundColor: _lavenderBg,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(
          kToolbarHeight + MediaQuery.of(context).padding.top,
        ),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_lavenderDeep, _lavenderMid],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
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
              padding: const EdgeInsets.fromLTRB(12, 10, 20, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 4),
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
                      Icons.assignment_ind_rounded,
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
                          'Medical Passport',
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
                          'Your verified health records',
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
                ],
              ),
            ),
          ),
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _fetchLatestRecord(user?.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildShimmerEffect();
          }
          if (snapshot.hasError) {
            return const Center(child: Text("Error fetching data"));
          }
          final data = snapshot.data;
          
          if (data == null) {
            return _buildEmptyState(context);
          }

          return _buildDataState(context, data, user?.name);
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _lavenderPale,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.no_sim_rounded, // or description
                size: 64,
                color: _lavenderLight,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No Records Found',
              style: GoogleFonts.manrope(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: _textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'The Hospital has not stored any HIPAA records for you yet.',
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(
                fontSize: 15,
                color: _textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerEffect() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      physics: const NeverScrollableScrollPhysics(),
      child: Shimmer.fromColors(
        baseColor: _lavenderPale,
        highlightColor: Colors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner Shimmer
            Container(
              height: 100,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            const SizedBox(height: 28),
            
            // Section Title Shimmer
            Container(
              height: 24,
              width: 140,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 14),
            
            // Info Card Shimmer
            Container(
              height: 220,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
            ),

            const SizedBox(height: 28),
            
            // Section Title Shimmer
            Container(
              height: 24,
              width: 120,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 14),
            
            // Vitals Grid Shimmer (2 columns, 2 rows)
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 110,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Container(
                    height: 110,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 110,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Container(
                    height: 110,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataState(BuildContext context, Map<String, dynamic> data, String? patientName) {
    final vitals = data['vitals'] as Map<String, dynamic>? ?? {};
    final diagnosis = data['diagnosis'] ?? 'Not recorded';
    final prescription = data['prescription'] ?? 'None';
    final doctorName = data['doctorName'] ?? 'Unknown Doctor';
    final date = (data['createdAt'] as Timestamp?)?.toDate();
    final dateString = date != null ? '${date.day}/${date.month}/${date.year}' : 'Unknown Date';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.green.shade50, Colors.green.shade100.withValues(alpha: 0.3)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.green.shade200, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.green.withValues(alpha: 0.1),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                )
              ]
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.verified_rounded, color: Colors.green.shade700, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Verified Health Record',
                        style: GoogleFonts.manrope(
                          color: Colors.green.shade800,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'This snapshot is authenticated and safe to share with other healthcare providers.',
                        style: GoogleFonts.manrope(
                          color: Colors.green.shade700,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          
          _sectionTitle('Patient Identity'),
          const SizedBox(height: 14),
          _infoCard([
            _infoRow('Legal Name', patientName ?? 'Unknown', Icons.person_outline_rounded),
            _infoRow('Last Visit Date', dateString, Icons.calendar_today_rounded),
            _infoRow('Attending Physician', doctorName, Icons.medical_information_outlined, isLast: true),
          ]),

          const SizedBox(height: 28),
          _sectionTitle('Latest Vitals'),
          const SizedBox(height: 14),
          if (vitals.isEmpty)
            _emptyCard('No vitals recorded in your latest visit.')
          else
            _vitalsGrid(vitals),

          const SizedBox(height: 28),
          _sectionTitle('Clinical Summary'),
          const SizedBox(height: 14),
          _infoCard([
            _infoRow('Primary Diagnosis', diagnosis, Icons.biotech_rounded, isMultiline: true),
            _infoRow('Active Prescriptions', prescription, Icons.medication_rounded, isMultiline: true, isLast: true),
          ]),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.manrope(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: _textPrimary,
        letterSpacing: -0.3,
      ),
    );
  }

  Widget _infoCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: _lavenderDeep.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _emptyCard(String text) {
    return Container(
      padding: const EdgeInsets.all(20),
      width: double.infinity,
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardBorder, width: 1.2),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: _textTertiary, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.manrope(color: _textSecondary, fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, IconData icon, {bool isMultiline = false, bool isLast = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      decoration: BoxDecoration(
        border: isLast ? null : Border(bottom: BorderSide(color: _cardBorder.withValues(alpha: 0.5), width: 1)),
      ),
      child: Row(
        crossAxisAlignment: isMultiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _lavenderPale,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: _lavenderMid),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    color: _textTertiary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value.isEmpty ? 'None' : value,
                  style: GoogleFonts.manrope(
                    fontSize: 15,
                    color: _textPrimary,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _vitalsGrid(Map<String, dynamic> vitals) {
    final List<Widget> items = [];
    if (vitals['blood_pressure'] != null && vitals['blood_pressure'].toString().isNotEmpty) {
      items.add(_vitalItem('Blood Pressure', vitals['blood_pressure'], Icons.favorite_border_rounded, Colors.redAccent));
    }
    if (vitals['pulse'] != null && vitals['pulse'].toString().isNotEmpty) {
      items.add(_vitalItem('Pulse', '${vitals['pulse']} bpm', Icons.monitor_heart_rounded, Colors.orange));
    }
    if (vitals['temperature'] != null && vitals['temperature'].toString().isNotEmpty) {
      items.add(_vitalItem('Temp', '${vitals['temperature']} °F', Icons.thermostat_rounded, Colors.blueAccent));
    }
    if (vitals['spo2'] != null && vitals['spo2'].toString().isNotEmpty) {
      items.add(_vitalItem('SpO2', '${vitals['spo2']} %', Icons.air_rounded, Colors.lightBlue));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final double itemWidth = (constraints.maxWidth - 16) / 2;
        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: items.map((item) => SizedBox(width: itemWidth, child: item)).toList(),
        );
      },
    );
  }

  Widget _vitalItem(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: _lavenderDeep.withValues(alpha: 0.05),
            blurRadius: 15,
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
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    color: _textTertiary,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: GoogleFonts.manrope(
              fontSize: 18,
              color: _textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
