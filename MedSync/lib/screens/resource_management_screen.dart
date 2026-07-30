import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../providers/auth_provider.dart';
import '../services/audit_service.dart';

class ResourceManagementScreen extends StatefulWidget {
  const ResourceManagementScreen({super.key});

  @override
  State<ResourceManagementScreen> createState() =>
      _ResourceManagementScreenState();
}

class _ResourceManagementScreenState extends State<ResourceManagementScreen> {
  // ── Teal Palette ──────────────────────────────────────────────────
  static const Color _tealPrimary = Color(0xFF00897B);
  static const Color _tealDark = Color(0xFF00695C);
  static const Color _tealDeep = Color(0xFF004D40);
  static const Color _tealLight = Color(0xFF4DB6AC);
  static const Color _tealAccent = Color(0xFF1DE9B6);
  static const Color _bgWhite = Color(0xFFF5F9F8);
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _textPrimary = Color(0xFF1A2E2A);
  static const Color _textMuted = Color(0xFF9CB0A9);
  static const Color _borderLight = Color(0xFFE0EDEA);
  static const Color _shadowColor = Color(0x0D004D40);

  // Live writeable resource state
  final Map<String, dynamic> _localResources = {
    'beds': {
      'icu': {'total': 0, 'in_use': 0},
      'general': {'total': 0, 'in_use': 0},
      'emergency': {'total': 0, 'in_use': 0},
    },
    'equipment': {
      'ventilators': {'total': 0, 'in_use': 0},
      'oxygen': {'total': 0, 'in_use': 0},
      'monitors': {'total': 0, 'in_use': 0},
    },
    'staff': {
      'nurses': {'total': 0, 'in_use': 0},
      'technicians': {'total': 0, 'in_use': 0},
    },
  };

  bool _isInit = true;
  bool _isSaving = false;
  bool _isHistoryExpanded = false;

  @override
  void didChangeDependencies() {
    if (_isInit) {
      final user = Provider.of<AuthProvider>(context).currentUser;
      if (user?.resources != null) {
        user!.resources!.forEach((cat, items) {
          if (_localResources.containsKey(cat)) {
            (items as Map).forEach((itemKey, value) {
              if (value is Map) {
                _localResources[cat][itemKey]['total'] = value['total'] ?? 0;
                _localResources[cat][itemKey]['in_use'] = value['in_use'] ?? 0;
              } else {
                _localResources[cat][itemKey]['total'] = value ?? 0;
              }
            });
          }
        });
      }
      _isInit = false;
      // HIPAA audit: log access to resource data
      AuditService.log(action: 'viewed', resource: 'resource_management');
    }
    super.didChangeDependencies();
  }

  Future<void> _saveResources() async {
    setState(() => _isSaving = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final uid = auth.currentUser!.uid;

    try {
      // 1. Update current snapshot on user doc
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'resources': _localResources,
      });

      // 2. Write a historical snapshot to resource_history collection
      //    This fixes the "overwrites previous state" gap — full audit trail
      await FirebaseFirestore.instance.collection('resource_history').add({
        'hospitalId': uid,
        'snapshot': _localResources,
        'savedAt': FieldValue.serverTimestamp(),
      });

      // 3. HIPAA audit log
      AuditService.log(
        action: 'updated',
        resource: 'resources',
        extra: {'hospitalId': uid},
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Resource usage saved and logged.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to save. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final uid = auth.currentUser?.uid;

    return Scaffold(
      backgroundColor: _bgWhite,
      appBar: _buildTealAppBar(),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Column(
              children: [
                // ── Resource sections ──
                _buildResourceSection(
                  'Hospital Beds',
                  'beds',
                  Icons.king_bed_rounded,
                  _tealPrimary,
                ),
                const SizedBox(height: 20),
                _buildResourceSection(
                  'Critical Equipment',
                  'equipment',
                  Icons.precision_manufacturing_rounded,
                  const Color(0xFFE65100),
                ),
                const SizedBox(height: 20),
                _buildResourceSection(
                  'On-Duty Staff',
                  'staff',
                  Icons.people_rounded,
                  _tealDark,
                ),
                const SizedBox(height: 32),

                // ── Critical alert if any resource is at 100% ──
                _buildCriticalAlerts(),

                const SizedBox(height: 24),

                // ── Save Button ──
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveResources,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _tealPrimary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: _tealPrimary.withValues(
                        alpha: 0.5,
                      ),
                      elevation: 2,
                      shadowColor: _tealPrimary.withValues(alpha: 0.3),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.save_rounded, size: 20),
                    label: Text(
                      _isSaving ? 'SAVING...' : 'SAVE & LOG CURRENT USAGE',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // ── Resource History (collapsible) ──
                if (uid != null) _buildHistorySection(uid),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Critical alerts ──
  Widget _buildCriticalAlerts() {
    final criticalItems = <String>[];
    _localResources.forEach((cat, items) {
      (items as Map).forEach((key, value) {
        final total = (value['total'] as int?) ?? 0;
        final inUse = (value['in_use'] as int?) ?? 0;
        if (total > 0 && inUse >= total) criticalItems.add(key.toUpperCase());
      });
    });
    if (criticalItems.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.redAccent.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: Colors.redAccent,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'CRITICAL — 100% CAPACITY REACHED',
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  criticalItems.join(' • '),
                  style: const TextStyle(color: Colors.redAccent, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── History Section ──
  Widget _buildHistorySection(String uid) {
    return Container(
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderLight),
        boxShadow: [
          BoxShadow(
            color: _shadowColor,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () =>
                setState(() => _isHistoryExpanded = !_isHistoryExpanded),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: _tealPrimary.withValues(alpha: 0.05),
                borderRadius: _isHistoryExpanded
                    ? const BorderRadius.vertical(top: Radius.circular(18))
                    : BorderRadius.circular(18),
                border: _isHistoryExpanded
                    ? const Border(bottom: BorderSide(color: Color(0xFFE0EDEA)))
                    : null,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.history_rounded,
                    color: _tealPrimary,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Resource Audit History',
                      style: TextStyle(
                        color: _tealPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Icon(
                    _isHistoryExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: _tealPrimary,
                  ),
                ],
              ),
            ),
          ),
          if (_isHistoryExpanded)
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('resource_history')
                  .where('hospitalId', isEqualTo: uid)
                  .orderBy('savedAt', descending: true)
                  .limit(10)
                  .snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(color: _tealPrimary),
                  );
                }
                final docs = snap.data!.docs;
                if (docs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'No history yet. Save resource usage to start tracking.',
                      style: TextStyle(color: _textMuted, fontSize: 13),
                    ),
                  );
                }
                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 16, color: Color(0xFFE0EDEA)),
                  itemBuilder: (context, i) {
                    final d = docs[i].data() as Map<String, dynamic>;
                    final ts = d['savedAt'];
                    String timeStr = '—';
                    if (ts != null) {
                      try {
                        final dt = (ts as dynamic).toDate() as DateTime;
                        timeStr = DateFormat('dd MMM yy – HH:mm').format(dt);
                      } catch (_) {}
                    }
                    // Quick summary: count total in_use across all
                    final snap2 = d['snapshot'] as Map<String, dynamic>? ?? {};
                    int totalInUse = 0;
                    snap2.forEach((cat, items) {
                      (items as Map).forEach((_, v) {
                        totalInUse += ((v as Map)['in_use'] as int? ?? 0);
                      });
                    });

                    return Row(
                      children: [
                        const Icon(Icons.circle, color: _tealPrimary, size: 8),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            timeStr,
                            style: const TextStyle(
                              color: _textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '$totalInUse items in use',
                          style: const TextStyle(
                            color: _textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildResourceSection(
    String title,
    String category,
    IconData icon,
    Color accentColor,
  ) {
    final items = _localResources[category] as Map<String, dynamic>;

    return Container(
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderLight),
        boxShadow: [
          BoxShadow(
            color: _shadowColor,
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.06),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              border: Border(bottom: BorderSide(color: _borderLight)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: accentColor, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title.toUpperCase(),
                    style: TextStyle(
                      color: accentColor,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                      fontSize: 12,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _tealPrimary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'IN USE / TOTAL',
                    style: TextStyle(
                      color: _textMuted,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: items.keys.map((key) {
                final data = items[key] as Map<String, dynamic>;
                final total = (data['total'] as int?) ?? 0;
                final inUse = (data['in_use'] as int?) ?? 0;
                final ratio = total > 0 ? inUse / total : 0.0;
                final isCritical = ratio >= 1.0;
                final isHigh = ratio >= 0.7;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                key.toUpperCase(),
                                style: const TextStyle(
                                  color: _textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$inUse of $total in use',
                                style: TextStyle(
                                  color: isCritical
                                      ? Colors.redAccent
                                      : _textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              _usageControl(
                                label: 'IN USE',
                                value: inUse,
                                max: total,
                                onChanged: (v) =>
                                    setState(() => data['in_use'] = v),
                                color: Colors.redAccent,
                              ),
                              Container(
                                width: 1,
                                height: 32,
                                color: _borderLight,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                              ),
                              _usageControl(
                                label: 'TOTAL',
                                value: total,
                                onChanged: (v) => setState(() {
                                  data['total'] = v;
                                  if ((data['in_use'] as int) > v) {
                                    data['in_use'] = v;
                                  }
                                }),
                                color: _tealPrimary,
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Stack(
                        children: [
                          Container(
                            height: 6,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: _borderLight,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                height: 6,
                                width: ratio.clamp(0.0, 1.0) *
                                    constraints.maxWidth,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(3),
                                  gradient: LinearGradient(
                                    colors: isCritical
                                        ? [Colors.redAccent, Colors.red]
                                        : isHigh
                                        ? [Colors.orangeAccent, Colors.orange]
                                        : [accentColor, _tealAccent],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _usageControl({
    required String label,
    required int value,
    int? max,
    required ValueChanged<int> onChanged,
    required Color color,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: color.withValues(alpha: 0.7),
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            _counterButton(Icons.remove_rounded, color, () {
              if (value > 0) onChanged(value - 1);
            }),
            const SizedBox(width: 10),
            Text(
              '$value',
              style: const TextStyle(
                color: _textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 10),
            _counterButton(Icons.add_rounded, color, () {
              if (max == null || value < max) onChanged(value + 1);
            }),
          ],
        ),
      ],
    );
  }

  Widget _counterButton(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
    );
  }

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
                    Icons.inventory_2_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Resource Usage Controller',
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
}
