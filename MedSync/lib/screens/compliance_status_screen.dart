import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/audit_service.dart';
import 'hipaa_data_entry_screen.dart';

class ComplianceStatusScreen extends StatefulWidget {
  const ComplianceStatusScreen({super.key});

  @override
  State<ComplianceStatusScreen> createState() => _ComplianceStatusScreenState();
}

class _ComplianceStatusScreenState extends State<ComplianceStatusScreen> {
  // ── Teal Palette ──────────────────────────────────────────────────
  static const Color _tealPrimary = Color(0xFF00897B);
  static const Color _tealDeep = Color(0xFF004D40);
  static const Color _tealLight = Color(0xFF4DB6AC);
  static const Color _bgWhite = Color(0xFFF5F9F8);
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _textPrimary = Color(0xFF1A2E2A);
  static const Color _textMuted = Color(0xFF9CB0A9);
  static const Color _borderLight = Color(0xFFE0EDEA);
  static const Color _shadowColor = Color(0x0D004D40);

  String _filterStatus = 'all';

  @override
  void initState() {
    super.initState();
    // HIPAA §164.312(b) — audit log this screen view
    AuditService.log(action: 'viewed', resource: 'compliance_status_screen');
  }

  @override
  Widget build(BuildContext context) {
    final hospitalId = Provider.of<AuthProvider>(context).currentUser?.uid;

    return Scaffold(
      backgroundColor: _bgWhite,
      appBar: _buildTealAppBar(),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            children: [
              // ── Filter Tabs ──
              _buildFilterTabs(),

              // ── Records List ──
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('medical_records')
                      .where('hospitalId', isEqualTo: hospitalId)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          'Error: ${snapshot.error}',
                          style: const TextStyle(color: Colors.red),
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(color: _tealPrimary),
                      );
                    }

                    final allDocs = snapshot.data?.docs ?? [];

                    // Sort by createdAt descending locally to avoid requiring a composite index
                    final List<QueryDocumentSnapshot> sortedDocs = List.from(
                      allDocs,
                    );
                    sortedDocs.sort((a, b) {
                      final aData = a.data() as Map<String, dynamic>;
                      final bData = b.data() as Map<String, dynamic>;
                      final aTime = aData['createdAt'] as Timestamp?;
                      final bTime = bData['createdAt'] as Timestamp?;
                      if (aTime == null && bTime == null) return 0;
                      if (aTime == null) return 1;
                      if (bTime == null) return -1;
                      return bTime.compareTo(aTime);
                    });

                    // Client-side filter by status tab
                    final docs = _filterStatus == 'all'
                        ? sortedDocs
                        : sortedDocs.where((doc) {
                            final d = doc.data() as Map<String, dynamic>;
                            final s = d['status'] ?? '';
                            if (_filterStatus == 'pending') {
                              return s == 'awaiting_doctor_validation';
                            }
                            if (_filterStatus == 'approved') {
                              return s == 'approved' || s == 'finalized';
                            }
                            if (_filterStatus == 'rejected') {
                              return s == 'rejected' ||
                                  s == 'rejected_needs_reupload';
                            }
                            return true;
                          }).toList();

                    if (docs.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: _tealPrimary.withValues(alpha: 0.08),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.playlist_remove_rounded,
                                color: _tealPrimary,
                                size: 40,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _filterStatus == 'all'
                                  ? 'No medical records found.'
                                  : 'No $_filterStatus records.',
                              style: const TextStyle(
                                color: _textMuted,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    // Summary stats bar
                    final total = allDocs.length;
                    final approved = allDocs.where((d) {
                      final s =
                          (d.data() as Map<String, dynamic>)['status'] ?? '';
                      return s == 'approved' || s == 'finalized';
                    }).length;
                    final complianceScore = total == 0
                        ? 100.0
                        : approved / total * 100;

                    return Column(
                      children: [
                        _buildSummaryBar(total, approved, complianceScore),
                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.all(20),
                            itemCount: docs.length,
                            itemBuilder: (context, index) {
                              final record =
                                  docs[index].data() as Map<String, dynamic>;
                              final recordId = docs[index].id;
                              return _buildRecordCard(
                                context,
                                record,
                                recordId,
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _tealPrimary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'New Record',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const HIPAADataEntryScreen()),
        ),
      ),
    );
  }

  // ── Filter Tabs ──
  Widget _buildFilterTabs() {
    const tabs = [
      ('all', 'All'),
      ('pending', 'Pending'),
      ('approved', 'Approved'),
      ('rejected', 'Rejected'),
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _bgWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderLight),
      ),
      child: Row(
        children: tabs.map((tab) {
          final isActive = _filterStatus == tab.$1;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _filterStatus = tab.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isActive ? _tealPrimary : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  tab.$2,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isActive ? Colors.white : _textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Summary Bar ──
  Widget _buildSummaryBar(int total, int approved, double score) {
    Color scoreColor = const Color(0xFF2E7D32);
    if (score < 80) scoreColor = Colors.orangeAccent;
    if (score < 50) scoreColor = Colors.redAccent;

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderLight),
        boxShadow: [
          BoxShadow(
            color: _shadowColor,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _summaryItem('Total', '$total', _tealPrimary),
          Container(width: 1, height: 30, color: _borderLight),
          _summaryItem('Approved', '$approved', const Color(0xFF2E7D32)),
          Container(width: 1, height: 30, color: _borderLight),
          _summaryItem(
            'HIPAA Score',
            '${score.toStringAsFixed(0)}%',
            scoreColor,
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(String label, String value, Color color) {
    return Column(
      children: [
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
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // ── Record Card ──
  Widget _buildRecordCard(
    BuildContext context,
    Map<String, dynamic> record,
    String recordId,
  ) {
    final status = record['status'] ?? 'pending';
    final doctorAdvice = record['doctorAdvice'];

    Color statusColor = Colors.orangeAccent;
    IconData statusIcon = Icons.hourglass_empty_rounded;
    if (status == 'approved' || status == 'finalized') {
      statusColor = const Color(0xFF2E7D32);
      statusIcon = Icons.verified_rounded;
    } else if (status == 'rejected' || status == 'rejected_needs_reupload') {
      statusColor = Colors.redAccent;
      statusIcon = Icons.cancel_rounded;
    } else if (status == 'awaiting_doctor_validation') {
      statusColor = _tealPrimary;
      statusIcon = Icons.pending_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderLight),
        boxShadow: [
          BoxShadow(
            color: _shadowColor,
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Coloured status bar
          Container(
            height: 4,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [statusColor, statusColor.withValues(alpha: 0.4)],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        record['patientName'] ?? 'Unknown Patient',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: _textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.3),
                        ),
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
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.medical_services_rounded,
                      size: 13,
                      color: _textMuted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Dr. ${record['doctorName'] ?? 'N/A'}',
                      style: const TextStyle(color: _textMuted, fontSize: 13),
                    ),
                  ],
                ),

                // Diagnosis pill
                if ((record['diagnosis'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _tealPrimary.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _tealPrimary.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.biotech_rounded,
                          size: 12,
                          color: _tealPrimary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${record['diagnosis']}',
                            style: const TextStyle(
                              color: _textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Vitals row (now populated)
                if (record['vitals'] != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _tealPrimary.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _tealPrimary.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _vitalChip(
                          'BP',
                          record['vitals']['blood_pressure'] ?? '—',
                        ),
                        _vitalDivider(),
                        _vitalChip('Pulse', record['vitals']['pulse'] ?? '—'),
                        _vitalDivider(),
                        _vitalChip(
                          'Temp',
                          record['vitals']['temperature'] ?? '—',
                        ),
                        _vitalDivider(),
                        _vitalChip('SpO2', record['vitals']['spo2'] ?? '—'),
                      ],
                    ),
                  ),
                ],

                // Clinical notes
                if ((record['clinical_notes'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Notes: ${record['clinical_notes']}',
                    style: const TextStyle(
                      color: _textMuted,
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],

                // Doctor feedback
                if (doctorAdvice != null &&
                    doctorAdvice.toString().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.redAccent.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.rate_review_rounded,
                              size: 12,
                              color: Colors.redAccent,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'DOCTOR FEEDBACK',
                              style: TextStyle(
                                color: Colors.redAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$doctorAdvice',
                          style: const TextStyle(
                            color: _textPrimary,
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Audit trail chip
                if (record['createdAt'] != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.history_rounded,
                        size: 11,
                        color: _textMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Logged: ${_formatTimestamp(record['createdAt'])}',
                        style: const TextStyle(color: _textMuted, fontSize: 10),
                      ),
                    ],
                  ),
                ],

                // Re-upload button
                if (status == 'rejected_needs_reupload') ...[
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const HIPAADataEntryScreen(),
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent.withValues(
                            alpha: 0.1,
                          ),
                          foregroundColor: Colors.redAccent,
                          elevation: 0,
                          side: const BorderSide(
                            color: Colors.redAccent,
                            width: 1,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                        icon: const Icon(Icons.upload_rounded, size: 14),
                        label: const Text(
                          'RE-UPLOAD',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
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
          boxShadow: [
            BoxShadow(
              color: Color(0x55004D40),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.verified_user_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Compliance Monitoring',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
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
        Text(
          label,
          style: const TextStyle(
            color: _textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: _tealPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _vitalDivider() =>
      Container(height: 28, width: 1, color: _borderLight);

  String _formatStatus(String status) {
    if (status == 'awaiting_doctor_validation') return 'PENDING REVIEW';
    if (status == 'rejected_needs_reupload') return 'RE-UPLOAD REQ';
    if (status == 'finalized') return 'FINALIZED';
    return status.toUpperCase();
  }

  String _formatTimestamp(dynamic ts) {
    if (ts == null) return '—';
    try {
      final dt = (ts as dynamic).toDate() as DateTime;
      return '${dt.day}/${dt.month}/${dt.year} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '—';
    }
  }
}
