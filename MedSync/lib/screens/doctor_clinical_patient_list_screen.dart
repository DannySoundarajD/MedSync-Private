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
    return Scaffold(
      backgroundColor: _deepSurface,
      appBar: AppBar(
        title: const Text(
          'Clinical Patient List',
          style: TextStyle(fontSize: 16),
        ),
        backgroundColor: _primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // ── Search & Filter Bar ──
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              onChanged: (val) =>
                  setState(() => _searchQuery = val.toLowerCase().trim()),
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search patient by name or ID...',
                hintStyle: TextStyle(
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
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('medical_records')
                  .where('doctorId', isEqualTo: widget.currentDocUid)
                  .where('status', isEqualTo: 'awaiting_doctor_validation')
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
                        ? 'No pending clinical patients'
                        : 'No patients match your search',
                    _searchQuery.isEmpty
                        ? Icons.task_alt_rounded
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
            ),
          ),
        ],
      ),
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
            style: const TextStyle(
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

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white, // Custom crisp white card color
      surfaceTintColor: Colors.transparent, // Avoid material 3 elevation tint
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: _successGreen.withValues(alpha: 0.2),
          width: 1,
        ), // Light green border
      ),
      elevation: 2,
      shadowColor: _successGreen.withValues(alpha: 0.15),
      child: InkWell(
        onTap: () => _authenticateAndNavigate(
          context,
          DoctorMedicalReviewScreen(recordId: id, recordData: data),
        ),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // ── Number on the left ──
              SizedBox(
                width: 24,
                child: Text(
                  '${index + 1}.',
                  style: TextStyle(
                    color: _textMuted.withValues(alpha: 0.7),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),

              const SizedBox(width: 4),

              // ── Patient Avatar ──
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _successGreen.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  pName.isNotEmpty ? pName[0].toUpperCase() : 'P',
                  style: const TextStyle(
                    color: _successGreen,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: _textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'ID: $patientId',
                      style: const TextStyle(
                        color: _textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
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
}
