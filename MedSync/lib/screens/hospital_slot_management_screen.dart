import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../providers/auth_provider.dart';
import '../providers/health_provider.dart';
import '../services/audit_service.dart';
import '../utils/constants.dart';

class HospitalSlotManagementScreen extends StatefulWidget {
  const HospitalSlotManagementScreen({super.key});

  @override
  State<HospitalSlotManagementScreen> createState() =>
      _HospitalSlotManagementScreenState();
}

class _HospitalSlotManagementScreenState
    extends State<HospitalSlotManagementScreen> {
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

  String? _selectedSpecialization;
  String? _selectedDoctorId;
  String? _selectedDoctorName;
  List<Map<String, dynamic>> _doctors = [];
  bool _isFetchingDoctors = false;
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 17, minute: 0);
  final TextEditingController _capacityController = TextEditingController(
    text: '7',
  );

  final List<String> _specializations = AppConstants.specializations;

  @override
  void initState() {
    super.initState();
    _loadDoctors();
  }

  @override
  void dispose() {
    _capacityController.dispose();
    super.dispose();
  }

  Future<void> _loadDoctors() async {
    if (_selectedSpecialization == null) {
      setState(() => _doctors = []);
      return;
    }
    setState(() => _isFetchingDoctors = true);
    final health = Provider.of<HealthProvider>(context, listen: false);
    final doctors = await health.getFilteredDoctors(_selectedSpecialization!);
    if (mounted) {
      setState(() {
        _doctors = doctors;
        _isFetchingDoctors = false;
        _selectedDoctorId = null;
        _selectedDoctorName = null;
      });
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      builder: (context, child) => Theme(
        data: ThemeData.light().copyWith(
          colorScheme: const ColorScheme.light(primary: _tealPrimary),
        ),
        child: child!,
      ),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _selectTime(BuildContext context, bool isStart) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
      builder: (context, child) => Theme(
        data: ThemeData.light().copyWith(
          colorScheme: const ColorScheme.light(primary: _tealPrimary),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startTime = picked;
        } else {
          _endTime = picked;
        }
      });
    }
  }

  void _createSlots() async {
    if (_selectedDoctorId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a doctor')));
      return;
    }

    // ── Validate start time is before end time ──
    final startMinutes = _startTime.hour * 60 + _startTime.minute;
    final endMinutes = _endTime.hour * 60 + _endTime.minute;
    if (endMinutes <= startMinutes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End time must be after start time.')),
      );
      return;
    }

    final capacity = int.tryParse(_capacityController.text) ?? 0;
    if (capacity <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid patient capacity.')),
      );
      return;
    }

    final health = Provider.of<HealthProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    try {
      await health.createSlot(
        doctorId: _selectedDoctorId!,
        doctorName: _selectedDoctorName!,
        specialization: _selectedSpecialization,
        hospitalId: auth.currentUser!.uid,
        hospitalName: auth.currentUser!.name,
        date: _selectedDate,
        startTime: _startTime,
        endTime: _endTime,
        capacity: capacity,
      );

      // HIPAA audit log
      AuditService.log(
        action: 'created',
        resource: 'slots',
        extra: {
          'doctorId': _selectedDoctorId,
          'date': _selectedDate.toIso8601String(),
          'capacity': capacity,
        },
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Slot created successfully.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to create slot. Please try again.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final hospital = auth.currentUser;

    return Scaffold(
      backgroundColor: _bgWhite,
      appBar: _buildTealAppBar('Slot Management', Icons.event_note_rounded),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Create New Schedule ──
                _sectionHeader(
                  'Create New Schedule',
                  Icons.add_circle_rounded,
                  _tealPrimary,
                ),
                const SizedBox(height: 20),

                // Specialization Selection
                _fieldLabel('Select Specialization'),
                const SizedBox(height: 8),
                _tealDropdown<String>(
                  value: _selectedSpecialization,
                  hint: 'Choose specialization',
                  icon: Icons.category_rounded,
                  items: _specializations
                      .map(
                        (s) =>
                            DropdownMenuItem<String>(value: s, child: Text(s)),
                      )
                      .toList(),
                  onChanged: (v) {
                    setState(() {
                      _selectedSpecialization = v;
                    });
                    _loadDoctors();
                  },
                ),

                const SizedBox(height: 16),

                // Doctor Selection
                _fieldLabel('Select Doctor'),
                const SizedBox(height: 8),
                if (_isFetchingDoctors)
                  const Center(
                    child: CircularProgressIndicator(color: _tealPrimary),
                  )
                else
                  _tealDropdown<String>(
                    value: _selectedDoctorId,
                    hint: 'Choose a doctor',
                    icon: Icons.medical_services_rounded,
                    items: _doctors
                        .map(
                          (d) => DropdownMenuItem<String>(
                            value: d['uid'] ?? d['id'],
                            child: Text(
                              '${d['name']} (${d['specialization'] ?? 'GP'})',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      setState(() {
                        _selectedDoctorId = v;
                        _selectedDoctorName = _doctors.firstWhere(
                          (d) => (d['uid'] ?? d['id']) == v,
                        )['name'];
                      });
                    },
                  ),

                const SizedBox(height: 20),

                // Date + Capacity row
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _fieldLabel('Date'),
                          const SizedBox(height: 8),
                          _tealPickerTile(
                            icon: Icons.calendar_today_rounded,
                            label: DateFormat(
                              'dd MMM yyyy',
                            ).format(_selectedDate),
                            onTap: () => _selectDate(context),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _fieldLabel('Patient Capacity'),
                          const SizedBox(height: 8),
                          _tealInputField(
                            controller: _capacityController,
                            hint: 'e.g. 7',
                            icon: Icons.people_rounded,
                            type: TextInputType.number,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Start + End Time row
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _fieldLabel('Start Time'),
                          const SizedBox(height: 8),
                          _tealPickerTile(
                            icon: Icons.access_time_rounded,
                            label: _startTime.format(context),
                            onTap: () => _selectTime(context, true),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _fieldLabel('End Time'),
                          const SizedBox(height: 8),
                          _tealPickerTile(
                            icon: Icons.access_time_filled_rounded,
                            label: _endTime.format(context),
                            onTap: () => _selectTime(context, false),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 32),

                // Generate Slots Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _createSlots,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _tealPrimary,
                      foregroundColor: Colors.white,
                      elevation: 2,
                      shadowColor: _tealPrimary.withValues(alpha: 0.3),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.auto_awesome_rounded, size: 20),
                    label: Text(
                      'GENERATE SLOTS',
                      style: GoogleFonts.manrope(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 40),

                // ── Existing Slots ──
                _sectionHeader(
                  'Existing Slots',
                  Icons.list_alt_rounded,
                  _tealDark,
                ),
                SizedBox(height: 16),

                StreamBuilder<QuerySnapshot>(
                  stream: hospital?.uid == null
                      ? const Stream.empty()
                      : FirebaseFirestore.instance
                            .collection('slots')
                            .where('hospitalId', isEqualTo: hospital!.uid)
                            .snapshots(),
                  builder: (context, snapshot) {
                    if (hospital?.uid == null) {
                      return const Center(
                        child: Text('Initializing Hospital Session...'),
                      );
                    }
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          'Error: ${snapshot.error}',
                          style: GoogleFonts.manrope(color: Colors.redAccent),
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

                    // Client-side filtering to avoid Firebase composite index requirement
                    final cutoffDate = DateTime.now().subtract(
                      Duration(days: 30),
                    );
                    final docs = allDocs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      try {
                        final dt = DateTime.parse(data['dateTime'] as String);
                        return dt.isAfter(cutoffDate) ||
                            dt.isAtSameMomentAs(cutoffDate);
                      } catch (_) {
                        return true;
                      }
                    }).toList();

                    if (docs.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: _cardWhite,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _borderLight),
                        ),
                        child: Center(
                          child: Text(
                            'No slots created yet.',
                            style: GoogleFonts.manrope(color: _textMuted, fontSize: 14),
                          ),
                        ),
                      );
                    }

                    final sortedDocs = List.from(docs);
                    sortedDocs.sort((a, b) {
                      final aData = a.data() as Map<String, dynamic>;
                      final bData = b.data() as Map<String, dynamic>;
                      // Use DateTime.parse for correct chronological sort
                      try {
                        return DateTime.parse(
                          aData['dateTime'] as String,
                        ).compareTo(
                          DateTime.parse(bData['dateTime'] as String),
                        );
                      } catch (_) {
                        return 0;
                      }
                    });

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: sortedDocs.length,
                      itemBuilder: (context, index) {
                        final data =
                            sortedDocs[index].data() as Map<String, dynamic>;
                        final dt = DateTime.parse(data['dateTime']);
                        final booked = data['bookedCount'] ?? 0;
                        final total = data['totalCapacity'] ?? 0;
                        final isFull = booked >= total && total > 0;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: _cardWhite,
                            borderRadius: BorderRadius.circular(16),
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
                            children: [

                              Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            data['doctorName'] ?? 'Unknown',
                                            style: GoogleFonts.manrope(
                                              fontWeight: FontWeight.w700,
                                              color: _textPrimary,
                                              fontSize: 14,
                                            ),
                                          ),
                                          if (data['doctorSpecialization'] !=
                                              null)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                top: 2,
                                              ),
                                              child: Text(
                                                data['doctorSpecialization'],
                                                style: GoogleFonts.manrope(
                                                  color: _tealPrimary
                                                      .withValues(alpha: 0.8),
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          SizedBox(height: 4),
                                          Text(
                                            '${DateFormat('MMM dd').format(dt)}  •  '
                                            '${DateFormat('hh:mm a').format(DateTime.parse(data['startTime'] ?? data['dateTime']))} – '
                                            '${DateFormat('hh:mm a').format(DateTime.parse(data['endTime'] ?? data['dateTime']))}',
                                            style: GoogleFonts.manrope(
                                              color: _textMuted,
                                              fontSize: 11,
                                            ),
                                          ),
                                          SizedBox(height: 6),
                                          Row(
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: isFull
                                                      ? Colors.red.withValues(
                                                          alpha: 0.08,
                                                        )
                                                      : _tealPrimary.withValues(
                                                          alpha: 0.08,
                                                        ),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color: isFull
                                                        ? Colors.red.withValues(
                                                            alpha: 0.3,
                                                          )
                                                        : _tealPrimary
                                                              .withValues(
                                                                alpha: 0.3,
                                                              ),
                                                  ),
                                                ),
                                                child: Text(
                                                  '$booked / $total Booked',
                                                  style: GoogleFonts.manrope(
                                                    color: isFull
                                                        ? Colors.red
                                                        : _tealPrimary,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        _buildAssignmentBadge(
                                          data['assignmentStatus'],
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            _iconBtn(
                                              Icons.edit_outlined,
                                              _tealPrimary,
                                              () => _showEditDialog(data),
                                            ),
                                            const SizedBox(width: 4),
                                            _iconBtn(
                                              Icons.delete_outline_rounded,
                                              Colors.redAccent,
                                              () => _confirmDelete(data['id']),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────

  PreferredSizeWidget _buildTealAppBar(String title, IconData icon) {
    return PreferredSize(
      preferredSize: Size.fromHeight(
        kToolbarHeight + MediaQuery.of(context).padding.top,
      ),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_tealDeep, _tealPrimary, _tealLight],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(28),
            bottomRight: Radius.circular(28),
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x40004D40),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Decorative icon box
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
                  child: Icon(icon, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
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
                        'Manage doctor schedules',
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
    );
  }

  Widget _sectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 22,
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
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 15),
        ),
        SizedBox(width: 10),
        Text(
          title,
          style: GoogleFonts.manrope(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _textPrimary,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String label) {
    return Text(
      label,
      style: GoogleFonts.manrope(
        color: _textMuted,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _tealInputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType type = TextInputType.text,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderLight),
        boxShadow: [
          BoxShadow(
            color: _shadowColor,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        keyboardType: type,
        style: GoogleFonts.manrope(color: _textPrimary, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.manrope(color: _textMuted, fontSize: 13),
          prefixIcon: Icon(icon, color: _tealPrimary, size: 18),
          filled: true,
          fillColor: _cardWhite,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _tealPrimary, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
        ),
      ),
    );
  }

  Widget _tealPickerTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: _cardWhite,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _borderLight),
          boxShadow: [
            BoxShadow(
              color: _shadowColor,
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, color: _tealPrimary, size: 18),
            SizedBox(width: 10),
            Text(
              label,
              style: GoogleFonts.manrope(
                color: _textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tealDropdown<T>({
    required T? value,
    required String hint,
    required IconData icon,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderLight),
        boxShadow: [
          BoxShadow(
            color: _shadowColor,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: DropdownButtonFormField<T>(
        initialValue: value,
        dropdownColor: _cardWhite,
        items: items,
        onChanged: onChanged,
        style: GoogleFonts.manrope(color: _textPrimary, fontSize: 13),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.manrope(color: _textMuted, fontSize: 13),
          prefixIcon: Icon(icon, color: _tealPrimary, size: 18),
          filled: true,
          fillColor: _cardWhite,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _tealPrimary, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
        ),
      ),
    );
  }

  Widget _iconBtn(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
    );
  }

  void _confirmDelete(String slotId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Session?'),
        content: const Text(
          'This will permanently remove this consultation session.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () async {
              final health = Provider.of<HealthProvider>(
                context,
                listen: false,
              );
              await health.deleteSlot(slotId);
              // HIPAA audit log
              AuditService.log(
                action: 'deleted',
                resource: 'slots',
                resourceId: slotId,
              );
              if (!context.mounted) return;
              Navigator.pop(context);
            },
            child: Text(
              'DELETE',
              style: GoogleFonts.manrope(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(Map<String, dynamic> data) {
    final TextEditingController editCapacityController = TextEditingController(
      text: (data['totalCapacity'] ?? 7).toString(),
    );
    DateTime editStartTime = DateTime.parse(
      data['startTime'] ?? data['dateTime'],
    );
    DateTime editEndTime = DateTime.parse(data['endTime'] ?? data['dateTime']);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Session'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: editCapacityController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Total Capacity'),
              ),
              const SizedBox(height: 16),
              ListTile(
                title: const Text('Start Time'),
                subtitle: Text(DateFormat('hh:mm a').format(editStartTime)),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.fromDateTime(editStartTime),
                  );
                  if (picked != null) {
                    setDialogState(() {
                      editStartTime = DateTime(
                        editStartTime.year,
                        editStartTime.month,
                        editStartTime.day,
                        picked.hour,
                        picked.minute,
                      );
                    });
                  }
                },
              ),
              ListTile(
                title: const Text('End Time'),
                subtitle: Text(DateFormat('hh:mm a').format(editEndTime)),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.fromDateTime(editEndTime),
                  );
                  if (picked != null) {
                    setDialogState(() {
                      editEndTime = DateTime(
                        editEndTime.year,
                        editEndTime.month,
                        editEndTime.day,
                        picked.hour,
                        picked.minute,
                      );
                    });
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: () async {
                final health = Provider.of<HealthProvider>(
                  context,
                  listen: false,
                );
                await health.updateSlot(
                  slotId: data['id'],
                  capacity: int.tryParse(editCapacityController.text) ?? 7,
                  startTime: editStartTime,
                  endTime: editEndTime,
                );
                if (!context.mounted) return;
                Navigator.pop(context);
              },
              child: const Text('SAVE CHANGES'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAssignmentBadge(String? status) {
    Color color;
    String label;
    switch (status) {
      case 'pending_doctor':
        color = Colors.orangeAccent;
        label = 'WAITING';
        break;
      case 'approved':
        color = const Color(0xFF2E7D32);
        label = 'READY';
        break;
      case 'rejected':
        color = Colors.redAccent;
        label = 'REJECTED';
        break;
      default:
        color = _textMuted;
        label = 'PENDING';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: GoogleFonts.manrope(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

