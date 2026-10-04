import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/health_provider.dart';

class SlotBookingScreen extends StatefulWidget {
  final Map<String, dynamic> doctor;
  final String? hospitalId;
  final String? hospitalName;
  final DateTime? initialDate;

  const SlotBookingScreen({
    super.key,
    required this.doctor,
    this.hospitalId,
    this.hospitalName,
    this.initialDate,
  });

  @override
  State<SlotBookingScreen> createState() => _SlotBookingScreenState();
}

class _SlotBookingScreenState extends State<SlotBookingScreen> {
  DateTime? _selectedSlot;
  String? _selectedSlotId;
  String? _selectedHospitalId;
  String? _selectedHospitalName;
  DateTime? _dateFilter;
  TimeOfDay? _timeFilter;

  // Patient lavender color palette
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

  @override
  void initState() {
    super.initState();
    _dateFilter = widget.initialDate;
  }

  @override
  Widget build(BuildContext context) {
    final health = Provider.of<HealthProvider>(context);
    final doctorUID = widget.doctor['uid'] ?? widget.doctor['id'];
    final hospitalID = widget.hospitalId;

    return Scaffold(
      backgroundColor: _lavenderBg,
      body: Column(
        children: [
          // ── Custom Header ─────────────────────────────────────────────
          _buildHeader(context),

          // ── Content ───────────────────────────────────────────────────
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Doctor info card
                      _buildDoctorCard(),
                      const SizedBox(height: 24),

                      // Available Slots section title
                      Row(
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
                            'Available Slots',
                            style: GoogleFonts.manrope(
                              color: _textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 17,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildSlotFilters(),
                      const SizedBox(height: 16),

                      // Slots grid
                      Expanded(
                        child: FutureBuilder<List<Map<String, dynamic>>>(
                          future: health.getAvailableSlots(
                            doctorId: doctorUID,
                            hospitalId: hospitalID,
                          ),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(
                                  color: _lavenderDeep,
                                  strokeWidth: 2,
                                ),
                              );
                            }

                            var slots = snapshot.data ?? [];

                            // Apply Filters
                            if (_dateFilter != null) {
                              slots = slots.where((s) {
                                final dt = DateTime.parse(s['dateTime']);
                                return dt.year == _dateFilter!.year &&
                                    dt.month == _dateFilter!.month &&
                                    dt.day == _dateFilter!.day;
                              }).toList();
                            }

                            if (_timeFilter != null) {
                              slots = slots.where((s) {
                                final dt = DateTime.parse(
                                  s['startTime'] ?? s['dateTime'],
                                );
                                return dt.hour >= _timeFilter!.hour;
                              }).toList();
                            }

                            if (slots.isEmpty) {
                              return Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 72,
                                      height: 72,
                                      decoration: BoxDecoration(
                                        color: _lavenderPale,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.event_busy_rounded,
                                        size: 36,
                                        color: _lavenderMid,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'No matching slots found',
                                      style: GoogleFonts.manrope(
                                        color: _textSecondary,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Try adjusting your filters',
                                      style: GoogleFonts.manrope(
                                        color: _textTertiary,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }

                            return GridView.builder(
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: MediaQuery.of(context).size.width > 600 ? 3 : 2,
                                childAspectRatio: 2.6,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                              itemCount: slots.length,
                              itemBuilder: (context, index) {
                                final slotData = slots[index];
                                final slot = DateTime.parse(slotData['dateTime']);
                                final isSelected = _selectedSlotId == slotData['id'];
                                final seatsLeft = (slotData['totalCapacity'] ?? 0) - (slotData['bookedCount'] ?? 0);
                                return InkWell(
                                  onTap: () => setState(() {
                                    _selectedSlot = slot;
                                    _selectedSlotId = slotData['id'];
                                    _selectedHospitalId =
                                        slotData['hospitalId'] ??
                                        widget.hospitalId ??
                                        ((widget.doctor['affiliatedHospitals'] as List?)
                                                    ?.isNotEmpty ==
                                                true
                                            ? (widget.doctor['affiliatedHospitals']
                                                      as List)
                                                    .first
                                            : 'unknown_hosp');
                                    _selectedHospitalName =
                                        slotData['hospitalName'] ??
                                        widget.hospitalName ??
                                        'Associated Hospital';
                                  }),
                                  borderRadius: BorderRadius.circular(16),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    decoration: BoxDecoration(
                                      gradient: isSelected
                                          ? const LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: [
                                                Color(0xFF5B3FA0),
                                                Color(0xFF7355B8),
                                              ],
                                            )
                                          : null,
                                      color: isSelected ? null : _white,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: isSelected
                                            ? _lavenderDeep
                                            : _cardBorder,
                                        width: isSelected ? 1.5 : 1,
                                      ),
                                      boxShadow: isSelected
                                          ? [
                                              BoxShadow(
                                                color: _lavenderDeep.withValues(alpha: 0.3),
                                                blurRadius: 12,
                                                offset: const Offset(0, 4),
                                              ),
                                            ]
                                          : [
                                              BoxShadow(
                                                color: _lavenderDeep.withValues(alpha: 0.05),
                                                blurRadius: 8,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                    ),
                                    alignment: Alignment.center,
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          '${DateFormat('hh:mm a').format(DateTime.parse(slotData['startTime'] ?? slotData['dateTime']))} - ${DateFormat('hh:mm a').format(DateTime.parse(slotData['endTime'] ?? slotData['dateTime']))}',
                                          style: GoogleFonts.manrope(
                                            color: isSelected
                                                ? _white
                                                : _textPrimary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                        const SizedBox(height: 3),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? _white.withValues(alpha: 0.2)
                                                : _lavenderPale,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            '$seatsLeft seat${seatsLeft == 1 ? '' : 's'} left',
                                            style: GoogleFonts.manrope(
                                              color: isSelected
                                                  ? _white
                                                  : _lavenderDeep,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),

                      // ── Confirm Button ─────────────────────────────────────
                      Padding(
                        padding: EdgeInsets.only(
                          top: 16,
                          bottom: 16 + MediaQuery.of(context).padding.bottom,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          height: 58,
                          child: ElevatedButton(
                            onPressed: _selectedSlot == null || health.isLoading
                                ? null
                                : () async {
                                    final nav = Navigator.of(context);
                                    final messenger = ScaffoldMessenger.of(context);
                                    try {
                                      await health.bookAppointment(
                                        slotId: _selectedSlotId!,
                                        doctorId:
                                            widget.doctor['uid'] ?? widget.doctor['id'],
                                        doctorName: widget.doctor['name'],
                                        hospitalId:
                                            _selectedHospitalId ??
                                            widget.hospitalId ??
                                            'unknown_hosp',
                                        hospitalName:
                                            _selectedHospitalName ??
                                            widget.hospitalName ??
                                            'Associated Hospital',
                                        slot: _selectedSlot!,
                                        force: true,
                                      );
                                      if (mounted) {
                                        nav.popUntil((route) => route.isFirst);
                                        messenger.showSnackBar(
                                          SnackBar(
                                            content: Row(
                                              children: [
                                                const Icon(
                                                  Icons.check_circle_outline_rounded,
                                                  color: Colors.white,
                                                  size: 18,
                                                ),
                                                const SizedBox(width: 10),
                                                const Text('Appointment Booked Successfully!'),
                                              ],
                                            ),
                                            backgroundColor: const Color(0xFF2EA66A),
                                            behavior: SnackBarBehavior.floating,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      if (mounted) {
                                        messenger.showSnackBar(
                                          SnackBar(
                                            content: Row(
                                              children: [
                                                const Icon(
                                                  Icons.error_outline_rounded,
                                                  color: Colors.white,
                                                  size: 18,
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    e.toString().replaceAll('Exception: ', ''),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            backgroundColor: Colors.redAccent,
                                            behavior: SnackBarBehavior.floating,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                          ),
                                        );
                                      }
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _lavenderDeep,
                              disabledBackgroundColor: _lavenderLight,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                              elevation: _selectedSlot != null ? 6 : 0,
                              shadowColor: _lavenderDeep.withValues(alpha: 0.4),
                            ),
                            child: health.isLoading
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.check_circle_outline_rounded,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        'CONFIRM BOOKING',
                                        style: GoogleFonts.manrope(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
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
          InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _white.withValues(alpha: 0.1)),
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: _white,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Text(
            'Select Slot',
            style: GoogleFonts.manrope(
              color: _white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDoctorCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardBorder),
        boxShadow: [
          BoxShadow(
            color: _lavenderDeep.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF5B3FA0), Color(0xFF7355B8)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Text(
                (widget.doctor['name'] as String? ?? 'D')[0].toUpperCase(),
                style: GoogleFonts.manrope(
                  fontSize: 22,
                  color: _white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.doctor['name'].toString().startsWith('Dr.')
                      ? widget.doctor['name']
                      : 'Dr. ${widget.doctor['name']}',
                  style: GoogleFonts.manrope(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _lavenderPale,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        widget.doctor['specialization'] ?? '',
                        style: GoogleFonts.manrope(
                          color: _lavenderDeep,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlotFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip(
            label: _dateFilter == null
                ? 'Filter Date'
                : DateFormat('MMM d').format(_dateFilter!),
            icon: Icons.calendar_today_rounded,
            isActive: _dateFilter != null,
            onTap: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: DateTime.now(),
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 30)),
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: const ColorScheme.light(
                        primary: _lavenderDeep,
                        onPrimary: _white,
                        surface: _white,
                        onSurface: _textPrimary,
                      ),
                    ),
                    child: child!,
                  );
                },
              );
              if (date != null) setState(() => _dateFilter = date);
            },
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: _timeFilter == null
                ? 'Morning/Afternoon'
                : 'After ${_timeFilter!.format(context)}',
            icon: Icons.access_time_rounded,
            isActive: _timeFilter != null,
            onTap: () async {
              final time = await showTimePicker(
                context: context,
                initialTime: const TimeOfDay(hour: 9, minute: 0),
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: const ColorScheme.light(
                        primary: _lavenderDeep,
                        onPrimary: _white,
                        surface: _white,
                        onSurface: _textPrimary,
                      ),
                    ),
                    child: child!,
                  );
                },
              );
              if (time != null) setState(() => _timeFilter = time);
            },
          ),
          if (_dateFilter != null || _timeFilter != null) ...[
            const SizedBox(width: 8),
            InkWell(
              onTap: () => setState(() {
                _dateFilter = null;
                _timeFilter = null;
              }),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE8E8),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFFB3B3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.close_rounded, size: 14, color: Colors.redAccent),
                    const SizedBox(width: 4),
                    Text(
                      'Reset',
                      style: GoogleFonts.manrope(
                        color: Colors.redAccent,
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
    );
  }

  Widget _buildFilterChip({
    required String label,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: isActive ? _lavenderDeep : _white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive ? _lavenderDeep : _cardBorder,
            width: isActive ? 1.5 : 1,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: _lavenderDeep.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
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
    );
  }
}
