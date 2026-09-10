import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/health_provider.dart';
import '../theme/app_theme.dart';

import 'package:google_fonts/google_fonts.dart';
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
      appBar: AppBar(
        title: Text(
          'Select Slot',
          style: GoogleFonts.manrope(
            color: AppTheme.lavLightText,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppTheme.lavLightText),
      ),
      backgroundColor: AppTheme.lavLightBg,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AppTheme.lavLightPrimary.withValues(
                    alpha: 0.1,
                  ),
                  child: Text(
                    widget.doctor['name'][0],
                    style: GoogleFonts.manrope(
                      fontSize: 24,
                      color: AppTheme.lavLightPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.doctor['name'].toString().startsWith('Dr.')
                          ? widget.doctor['name']
                          : 'Dr. ${widget.doctor['name']}',
                      style: GoogleFonts.manrope(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.lavLightText,
                      ),
                    ),
                    Text(
                      widget.doctor['specialization'],
                      style: GoogleFonts.manrope(
                        color: AppTheme.lavLightTextSecondary.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            SizedBox(height: 40),
            Text(
              'Available Slots',
              style: GoogleFonts.manrope(
                color: AppTheme.lavLightText,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 12),
            _buildSlotFilters(),
            const SizedBox(height: 16),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: health.getAvailableSlots(
                  doctorId: doctorUID,
                  hospitalId: hospitalID,
                ),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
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
                          Icon(
                            Icons.event_busy,
                            size: 48,
                            color: AppTheme.lavLightMid.withValues(alpha: 0.3),
                          ),
                          SizedBox(height: 16),
                          Text(
                            'No matching slots found.',
                            style: GoogleFonts.manrope(
                              color: AppTheme.lavLightTextTertiary,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return GridView.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: MediaQuery.of(context).size.width > 600 ? 3 : 2,
                      childAspectRatio: 2.8,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: slots.length,
                    itemBuilder: (context, index) {
                      final slotData = slots[index];
                      final slot = DateTime.parse(slotData['dateTime']);
                      final isSelected = _selectedSlotId == slotData['id'];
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
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.lavLightPrimary
                                : Colors.white,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.lavLightPrimary
                                  : AppTheme.lavLightBorder,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: AppTheme.lavLightPrimary
                                          .withValues(alpha: 0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '${DateFormat('hh:mm a').format(DateTime.parse(slotData['startTime'] ?? slotData['dateTime']))} - ${DateFormat('hh:mm a').format(DateTime.parse(slotData['endTime'] ?? slotData['dateTime']))}',
                                style: GoogleFonts.manrope(
                                  color: isSelected
                                      ? Colors.white
                                      : AppTheme.lavLightText,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                '${(slotData['totalCapacity'] ?? 0) - (slotData['bookedCount'] ?? 0)} Seats Left',
                                style: GoogleFonts.manrope(
                                  color: isSelected
                                      ? Colors.white.withValues(alpha: 0.9)
                                      : AppTheme.lavLightPrimary,
                                  fontSize: 12,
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
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 56,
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
                              const SnackBar(
                                content: Text(
                                  'Appointment Booked Successfully!',
                                ),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Error: ${e.toString().replaceAll('Exception: ', '')}',
                                ),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.lavLightPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 5,
                ),
                child: health.isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                        'CONFIRM BOOKING',
                        style: GoogleFonts.manrope(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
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
              );
              if (time != null) setState(() => _timeFilter = time);
            },
          ),
          if (_dateFilter != null || _timeFilter != null) ...[
            SizedBox(width: 8),
            TextButton(
              onPressed: () => setState(() {
                _dateFilter = null;
                _timeFilter = null;
              }),
              child: Text(
                'Reset',
                style: GoogleFonts.manrope(color: Colors.redAccent, fontSize: 12),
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
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppTheme.lavLightPrimary : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive
                ? AppTheme.lavLightPrimary
                : AppTheme.lavLightBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isActive ? Colors.white : AppTheme.lavLightPrimary,
            ),
            SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.manrope(
                color: isActive ? Colors.white : AppTheme.lavLightText,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}




