import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:local_auth/local_auth.dart' as biometric_auth;
import 'doctor_medical_review_screen.dart';

class DoctorClinicalPatientListScreen extends StatefulWidget {
  final String currentDocUid;

  const DoctorClinicalPatientListScreen({
    super.key,
    required this.currentDocUid,
  });

  @override
  State<DoctorClinicalPatientListScreen> createState() =>
      _DoctorClinicalPatientListScreenState();
}

class _DoctorClinicalPatientListScreenState
    extends State<DoctorClinicalPatientListScreen> {
  // Colors
  static const Color _primaryBlue = Color(0xFF1565C0);
  static const Color _deepSurface = Color(0xFFF0F6FF);
  static const Color _textPrimary = Color(0xFF0D2137);
  static const Color _textMuted = Color(0xFF3D5A73);
  static const Color _successGreen = Color(0xFF2E7D32);

  String _searchQuery = '';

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
          localizedReason: 'Authenticate to access patient HIPAA records.',
        );
      } else {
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
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: _deepSurface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0D47A1), Color(0xFF1565C0), Color(0xFF1976D2)],
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Color(0x441565C0),
                blurRadius: 16,
                offset: Offset(0, 4),
              ),
            ],
          ),
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
        leading: Padding(
          padding: const EdgeInsets.only(left: 12.0, top: 8.0, bottom: 8.0),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
                size: 18,
              ),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.people_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Clinical Patient List',
              style: GoogleFonts.manrope(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
        bottom: TabBar(
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withValues(alpha: 0.7),
          labelStyle: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 14),
          unselectedLabelStyle: GoogleFonts.manrope(fontWeight: FontWeight.w600, fontSize: 14),
          tabs: const [
            Tab(text: 'Pending Approval'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: Column(
        children: [
          // ── Search & Filter Bar ──
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              onChanged: (val) =>
                  setState(() => _searchQuery = val.toLowerCase().trim()),
              style: GoogleFonts.manrope(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search patient by name or ID...',
                hintStyle: GoogleFonts.manrope(
                  color: _textMuted.withValues(alpha: 0.6),
                  fontSize: 14,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: _primaryBlue,
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 0,
                  horizontal: 16,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: _primaryBlue.withValues(alpha: 0.2),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _primaryBlue, width: 1.5),
                ),
              ),
            ),
          ),

          Expanded(
            child: TabBarView(
              children: [
                _buildPatientList('awaiting_doctor_validation'),
                _buildPatientList('finalized'),
              ],
            ),
          ),
        ],
      ),
    ));
  }

  Widget _buildPatientList(String statusStr) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('medical_records')
          .where('doctorId', isEqualTo: widget.currentDocUid)
          .where('status', isEqualTo: statusStr)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              color: _successGreen,
              strokeWidth: 2,
            ),
          );
        }

        // Fetch and filter documents
        final allDocs = snapshot.data?.docs ?? [];
        final docs = allDocs.where((doc) {
          if (_searchQuery.isEmpty) return true;
          final data = doc.data() as Map<String, dynamic>;
          final pName = (data['patientName'] ?? '')
              .toString()
              .toLowerCase();
          final pId = (data['patientId'] ?? '')
              .toString()
              .toLowerCase();
          return pName.contains(_searchQuery) ||
              pId.contains(_searchQuery);
        }).toList();

        if (docs.isEmpty) {
          return _buildEmptyState(
            _searchQuery.isEmpty
                ? (statusStr == 'finalized'
                    ? 'No approved patients'
                    : 'No pending clinical patients')
                : 'No patients match your search',
            _searchQuery.isEmpty
                ? (statusStr == 'finalized'
                    ? Icons.history_rounded
                    : Icons.task_alt_rounded)
                : Icons.search_off_rounded,
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            return _buildMedicalReviewListTile(
              context,
              index,
              docs[index].id,
              data,
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _primaryBlue.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: _textMuted, size: 28),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: GoogleFonts.manrope(
              color: _textMuted,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicalReviewListTile(
    BuildContext context,
    int index,
    String id,
    Map<String, dynamic> data,
  ) {
    String pName = data['patientName'] ?? 'Unknown';
    if (pName.isNotEmpty) {
      pName = pName[0].toUpperCase() + pName.substring(1);
    }
    final patientId = data['patientId'] ?? 'N/A';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _primaryBlue.withValues(alpha: 0.1),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: _primaryBlue.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => _authenticateAndNavigate(
          context,
          DoctorMedicalReviewScreen(recordId: id, recordData: data),
        ),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Avatar with gradient
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_primaryBlue, Color(0xFF1976D2)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: _primaryBlue.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  pName.isNotEmpty ? pName[0].toUpperCase() : 'P',
                  style: GoogleFonts.manrope(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pName,
                      style: GoogleFonts.manrope(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: _textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.fingerprint_rounded,
                          color: _textMuted,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'ID: $patientId',
                            style: GoogleFonts.manrope(
                              color: _textMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _primaryBlue.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: _primaryBlue,
                  size: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
