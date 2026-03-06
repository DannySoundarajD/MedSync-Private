import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'hipaa_data_entry_screen.dart';

class ComplianceStatusScreen extends StatefulWidget {
  const ComplianceStatusScreen({super.key});

  @override
  State<ComplianceStatusScreen> createState() => _ComplianceStatusScreenState();
}

class _ComplianceStatusScreenState extends State<ComplianceStatusScreen> {
  // ── Teal Palette ──────────────────────────────────────────────────
  static const Color _tealPrimary  = Color(0xFF00897B);
  static const Color _tealDark    = Color(0xFF00695C);
  static const Color _tealDeep    = Color(0xFF004D40);
  static const Color _tealLight   = Color(0xFF4DB6AC);
  static const Color _tealAccent  = Color(0xFF1DE9B6);
  static const Color _bgWhite     = Color(0xFFF5F9F8);
  static const Color _cardWhite   = Color(0xFFFFFFFF);
  static const Color _textPrimary = Color(0xFF1A2E2A);
  static const Color _textMuted   = Color(0xFF9CB0A9);
  static const Color _borderLight = Color(0xFFE0EDEA);
  static const Color _shadowColor = Color(0x0D004D40);

  @override
  Widget build(BuildContext context) {
    final hospitalId = Provider.of<AuthProvider>(context).currentUser?.uid;

    return Scaffold(
      backgroundColor: _bgWhite,
      appBar: _buildTealAppBar(),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('medical_records')
            .where('hospitalId', isEqualTo: hospitalId)
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: _tealPrimary));
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _tealPrimary.withOpacity(0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.playlist_remove_rounded, color: _tealPrimary, size: 40),
                  ),
                  const SizedBox(height: 16),
                  const Text('No medical records found.',
                      style: TextStyle(color: _textMuted, fontSize: 15)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final record   = docs[index].data() as Map<String, dynamic>;
              final recordId = docs[index].id;
              final status   = record['status'] ?? 'pending';
              final doctorAdvice = record['doctorAdvice'];

              // Status colour mapping
              Color statusColor = Colors.orangeAccent;
              IconData statusIcon = Icons.hourglass_empty_rounded;
              if (status == 'approved' || status == 'finalized') {
                statusColor = const Color(0xFF2E7D32);
                statusIcon  = Icons.verified_rounded;
              } else if (status == 'rejected' || status == 'rejected_needs_reupload') {
                statusColor = Colors.redAccent;
                statusIcon  = Icons.cancel_rounded;
              } else if (status == 'awaiting_doctor_validation') {
                statusColor = _tealPrimary;
                statusIcon  = Icons.pending_rounded;
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: _cardWhite,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _borderLight),
                  boxShadow: [
                    BoxShadow(color: _shadowColor, blurRadius: 16, offset: const Offset(0, 4)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Coloured status accent bar
                    Container(
                      height: 4,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                            colors: [statusColor, statusColor.withOpacity(0.4)]),
                        borderRadius:
                            const BorderRadius.vertical(top: Radius.circular(18)),
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Patient name + status badge
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  record['patientName'] ?? 'Unknown Patient',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                      color: _textPrimary),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: statusColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: statusColor.withOpacity(0.3)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(statusIcon, color: statusColor, size: 11),
                                    const SizedBox(width: 5),
                                    Text(
                                      _formatStatus(status),
                                      style: TextStyle(
                                          color: statusColor,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 8),
                          Row(children: [
                            const Icon(Icons.medical_services_rounded,
                                size: 13, color: _textMuted),
                            const SizedBox(width: 6),
                            Text('Dr. ${record['doctorName'] ?? 'N/A'}',
                                style: const TextStyle(
                                    color: _textMuted, fontSize: 13)),
                          ]),

                          // Vitals row
                          if (record['vitals'] != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: _tealPrimary.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: _tealPrimary.withOpacity(0.15)),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: [
                                  _vitalChip('BP', record['vitals']['blood_pressure'] ?? '—'),
                                  _vitalDivider(),
                                  _vitalChip('Pulse', record['vitals']['pulse'] ?? '—'),
                                  _vitalDivider(),
                                  _vitalChip('Temp', record['vitals']['temperature'] ?? '—'),
                                  _vitalDivider(),
                                  _vitalChip('SpO2', record['vitals']['spo2'] ?? '—'),
                                ],
                              ),
                            ),
                          ],

                          // Clinical notes
                          if ((record['clinical_notes'] ?? '').isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text('Notes: ${record['clinical_notes']}',
                                style: const TextStyle(
                                    color: _textMuted, fontSize: 12,
                                    fontStyle: FontStyle.italic)),
                          ],

                          // Doctor feedback
                          if (doctorAdvice != null &&
                              doctorAdvice.toString().isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.redAccent.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: Colors.redAccent.withOpacity(0.2)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(children: [
                                    Icon(Icons.rate_review_rounded,
                                        size: 12, color: Colors.redAccent),
                                    SizedBox(width: 6),
                                    Text('DOCTOR FEEDBACK',
                                        style: TextStyle(
                                            color: Colors.redAccent,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.5)),
                                  ]),
                                  const SizedBox(height: 6),
                                  Text(doctorAdvice,
                                      style: const TextStyle(
                                          color: _textPrimary,
                                          fontSize: 12,
                                          fontStyle: FontStyle.italic)),
                                ],
                              ),
                            ),
                          ],

                          // Re-upload button
                          if (status == 'rejected_needs_reupload') ...[
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: () => Navigator.push(context,
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              const HIPAADataEntryScreen())),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        Colors.redAccent.withOpacity(0.1),
                                    foregroundColor: Colors.redAccent,
                                    elevation: 0,
                                    side: const BorderSide(
                                        color: Colors.redAccent, width: 1),
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10)),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 10),
                                  ),
                                  icon: const Icon(Icons.upload_rounded, size: 14),
                                  label: const Text('RE-UPLOAD',
                                      style: TextStyle(
                                          fontSize: 12, fontWeight: FontWeight.w700)),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────

  PreferredSizeWidget _buildTealAppBar() {
    return PreferredSize(
      preferredSize: const Size.fromHeight(kToolbarHeight),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_tealDeep, _tealPrimary, _tealLight],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [BoxShadow(color: Color(0x55004D40), blurRadius: 12, offset: Offset(0, 4))],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.verified_user_rounded, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('Compliance Monitoring',
                      style: TextStyle(
                          color: Colors.white, fontSize: 18,
                          fontWeight: FontWeight.w700, letterSpacing: 0.4)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _vitalChip(String label, String value) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(
                color: _textMuted, fontSize: 9, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(value,
            style: const TextStyle(
                color: _tealPrimary, fontSize: 12, fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _vitalDivider() => Container(
        height: 28, width: 1, color: _borderLight);

  String _formatStatus(String status) {
    if (status == 'awaiting_doctor_validation') return 'PENDING REVIEW';
    if (status == 'rejected_needs_reupload')    return 'RE-UPLOAD REQ';
    if (status == 'finalized')                  return 'FINALIZED';
    return status.toUpperCase();
  }
}
