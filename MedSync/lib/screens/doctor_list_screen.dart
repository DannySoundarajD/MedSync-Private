import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart' as local_auth;
import '../services/chat_service.dart';
import '../theme/app_theme.dart';
import 'chat_screen.dart';

import '../models/user_model.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import '../providers/health_provider.dart';
import '../models/hospital_model.dart';
import 'slot_booking_screen.dart';
import 'ai_chat_screen.dart';

class DoctorListScreen extends StatefulWidget {
  final bool isBookingMode;
  final String? suggestedSpecialization;

  const DoctorListScreen({
    super.key,
    this.isBookingMode = false,
    this.suggestedSpecialization,
  });

  @override
  State<DoctorListScreen> createState() => _DoctorListScreenState();
}

class _DoctorListScreenState extends State<DoctorListScreen> {
  String _searchName = '';
  String? _selectedHospital;
  DateTime? _selectedDate;

  final TextEditingController _searchController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final chatService = ChatService();
    final auth = Provider.of<local_auth.AuthProvider>(context);
    final health = Provider.of<HealthProvider>(context);
    final currentUser = auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isBookingMode ? 'Select a Doctor' : 'Chat With a Doctor',
          style: const TextStyle(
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
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
        children: [
          _buildFilterBar(health),
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: chatService.getDoctors(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                var doctors = snapshot.data ?? [];

                // AI Suggestion Filter
                if (widget.suggestedSpecialization != null &&
                    widget.isBookingMode) {
                  final suggested = widget.suggestedSpecialization!
                      .toLowerCase();
                  doctors = doctors.where((d) {
                    final spec = (d['specialization'] as String? ?? '')
                        .toLowerCase();
                    return _matchesSpecialization(spec, suggested);
                  }).toList();
                }

                // UI Filters
                if (_searchName.isNotEmpty) {
                  doctors = doctors
                      .where(
                        (d) => (d['name'] ?? '').toLowerCase().contains(
                          _searchName.toLowerCase(),
                        ),
                      )
                      .toList();
                }

                if (_selectedHospital != null) {
                  doctors = doctors.where((d) {
                    final affiliated = d['affiliatedHospitals'] as List? ?? [];
                    return affiliated.contains(_selectedHospital);
                  }).toList();
                }

                if (widget.isBookingMode) {
                  // If date is selected, filter by that specific date
                  if (_selectedDate != null) {
                    return FutureBuilder<QuerySnapshot>(
                      future: FirebaseFirestore.instance
                          .collection('slots')
                          .where(
                            'dateTime',
                            isGreaterThanOrEqualTo: DateTime(
                              _selectedDate!.year,
                              _selectedDate!.month,
                              _selectedDate!.day,
                            ).toIso8601String(),
                          )
                          .where(
                            'dateTime',
                            isLessThanOrEqualTo: DateTime(
                              _selectedDate!.year,
                              _selectedDate!.month,
                              _selectedDate!.day,
                              23,
                              59,
                              59,
                            ).toIso8601String(),
                          )
                          .get(),
                      builder: (context, slotSnapshot) {
                        if (slotSnapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        final Map<String, int> slotCounts = {};
                        final Map<String, QueryDocumentSnapshot>
                        firstSlotForDoctor = {};
                        for (var doc in slotSnapshot.data?.docs ?? []) {
                          if (doc.get('assignmentStatus') == 'approved') {
                            final dId = doc.get('doctorId');
                            slotCounts[dId] = (slotCounts[dId] ?? 0) + 1;
                            firstSlotForDoctor.putIfAbsent(dId, () => doc);
                          }
                        }

                        final filteredDoctors = doctors
                            .where(
                              (d) =>
                                  slotCounts.containsKey(d['uid'] ?? d['id']),
                            )
                            .toList();
                        return _buildDoctorList(
                          filteredDoctors,
                          currentUser,
                          slotCounts: slotCounts,
                          firstSlots: firstSlotForDoctor,
                        );
                      },
                    );
                  }
                  // If no date selected, filter by ANY future approved slot
                  else {
                    return FutureBuilder<QuerySnapshot>(
                      future: FirebaseFirestore.instance
                          .collection('slots')
                          .where('assignmentStatus', isEqualTo: 'approved')
                          .get(),
                      builder: (context, slotSnapshot) {
                        if (slotSnapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        final Map<String, int> slotCounts = {};
                        final Map<String, QueryDocumentSnapshot>
                        firstSlotForDoctor = {};
                        for (var doc in slotSnapshot.data?.docs ?? []) {
                          final dId = doc.get('doctorId');
                          slotCounts[dId] = (slotCounts[dId] ?? 0) + 1;
                          firstSlotForDoctor.putIfAbsent(dId, () => doc);
                        }

                        final filteredDoctors = doctors
                            .where(
                              (d) =>
                                  slotCounts.containsKey(d['uid'] ?? d['id']),
                            )
                            .toList();
                        return _buildDoctorList(
                          filteredDoctors,
                          currentUser,
                          slotCounts: slotCounts,
                          firstSlots: firstSlotForDoctor,
                        );
                      },
                    );
                  }
                }

                return _buildDoctorList(doctors, currentUser);
              },
            ),
          ),
        ],
      ),
        ),
      ),
    );
  }

  Widget _buildDoctorList(
    List<Map<String, dynamic>> doctors,
    MedSyncUser? currentUser, {
    Map<String, int>? slotCounts,
    Map<String, QueryDocumentSnapshot>? firstSlots,
  }) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!widget.isBookingMode) ...[
          _buildAICard(context),
          const SizedBox(height: 24),
        ],
        if (doctors.isEmpty)
          _buildEmptyState()
        else ...[
          Text(
            widget.isBookingMode
                ? 'Select a Doctor to Book Slots'
                : 'Available Doctors',
            style: const TextStyle(
              color: AppTheme.lavLightTextSecondary,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 12),
          ...doctors.map((doctor) {
            final doctorId = doctor['uid'] ?? doctor['id'];
            final count = slotCounts?[doctorId] ?? 0;
            final firstSlot = firstSlots?[doctorId];
            return _buildDoctorTile(
              context,
              doctor,
              currentUser,
              slotCount: count,
              quickBookSlot: firstSlot,
            );
          }),
        ],
      ],
    );
  }

  Widget _buildFilterBar(HealthProvider health) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: (val) => setState(() => _searchName = val),
            decoration: InputDecoration(
              hintText: 'Search by doctor name...',
              prefixIcon: const Icon(
                Icons.search,
                color: AppTheme.lavLightPrimary,
              ),
              filled: true,
              fillColor: AppTheme.lavLightBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip(
                  label: _selectedHospital ?? 'Hospital',
                  icon: Icons.local_hospital_rounded,
                  isActive: _selectedHospital != null,
                  onTap: () => _showHospitalPicker(health),
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  label: _selectedDate == null
                      ? 'Date'
                      : '${_selectedDate!.day}/${_selectedDate!.month}',
                  icon: Icons.calendar_today_rounded,
                  isActive: _selectedDate != null,
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 30)),
                    );
                    if (date != null) setState(() => _selectedDate = date);
                  },
                ),
                const SizedBox(width: 8),
                if (_selectedHospital != null ||
                    _selectedDate != null ||
                    _searchName.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _searchName = '';
                        _searchController.clear();
                        _selectedHospital = null;
                        _selectedDate = null;
                      });
                    },
                    child: const Text(
                      'Clear',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _matchesSpecialization(String docSpec, String suggestedSpec) {
    if (docSpec.contains(suggestedSpec) || suggestedSpec.contains(docSpec)) {
      return true;
    }

    // Common mappings
    final mappings = {
      'gp': [
        'general physician',
        'general medicine',
        'internal medicine',
        'physician',
        'physicain',
      ],
      'general physician': [
        'gp',
        'general medicine',
        'internal medicine',
        'physician',
        'physicain',
      ],
      'cardiologist': ['cardiology', 'heart specialist'],
      'dermatologist': ['dermatology', 'skin specialist'],
      'pediatrician': ['pediatrics', 'child specialist'],
      'dentist': ['dental', 'orthodontist'],
    };

    for (var entry in mappings.entries) {
      if (suggestedSpec.contains(entry.key) ||
          entry.key.contains(suggestedSpec)) {
        for (var synonym in entry.value) {
          if (docSpec.contains(synonym)) return true;
        }
      }
    }
    return false;
  }

  Widget _buildFilterChip({
    required String label,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    // Special color for Hospitals as requested
    final bool isHospitalChip = icon == Icons.local_hospital_rounded;
    final Color textColor = isActive
        ? Colors.white
        : (isHospitalChip ? AppTheme.lavLightPrimary : AppTheme.lavLightText);

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppTheme.lavLightPrimary : AppTheme.lavLightBg,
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
              size: 16,
              color: isActive ? Colors.white : AppTheme.lavLightPrimary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: textColor,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showHospitalPicker(HealthProvider health) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Filter by Hospital',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.lavLightText,
                ),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: StreamBuilder<List<HospitalInfo>>(
                  stream: health.getHospitalsStream(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final hospitals = snapshot.data ?? [];
                    if (hospitals.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          'No hospitals available.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      );
                    }
                    return ListView.builder(
                      shrinkWrap: true,
                      itemCount: hospitals.length,
                      itemBuilder: (context, index) {
                        final h = hospitals[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.location_city_rounded,
                            color: AppTheme.lavLightPrimary,
                          ),
                          title: Text(
                            h.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.lavLightPrimary,
                            ),
                          ),
                          subtitle: Text(
                            h.location,
                            style: const TextStyle(fontSize: 12),
                          ),
                          onTap: () {
                            setState(() => _selectedHospital = h.id);
                            Navigator.pop(context);
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAICard(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AIChatScreen()),
      ),
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.lavLightPrimary, AppTheme.lavLightMid],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppTheme.lavLightPrimary.withValues(alpha: 0.2),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.psychology_outlined,
                color: Colors.white,
                size: 32,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AI Medical Assistant',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Chat with Catalyst AI for instant medical insights',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white24,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Column(
      children: [
        const SizedBox(height: 40),
        Icon(
          Icons.medical_services_outlined,
          size: 80,
          color: Colors.white.withValues(alpha: 0.2),
        ),
        const SizedBox(height: 16),
        const Text(
          'No doctors available for booking yet.',
          style: TextStyle(color: Colors.white54, fontSize: 16),
        ),
        const SizedBox(height: 8),
        const Text(
          'Available slots appear once doctors approve them.',
          style: TextStyle(color: Colors.white38),
        ),
      ],
    );
  }

  Widget _buildDoctorTile(
    BuildContext context,
    Map<String, dynamic> doctor,
    MedSyncUser? currentUser, {
    int slotCount = 0,
    QueryDocumentSnapshot? quickBookSlot,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          final auth = Provider.of<local_auth.AuthProvider>(
            context,
            listen: false,
          );
          final currentUser = auth.currentUser;
          if (currentUser == null) return;

          if (widget.isBookingMode) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SlotBookingScreen(
                  doctor: doctor,
                  hospitalId: _selectedHospital,
                  initialDate: _selectedDate,
                ),
              ),
            );
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatScreen(
                  otherUserId: doctor['uid'],
                  otherUserName: doctor['name'] ?? 'Doctor',
                  myName: currentUser.name,
                ),
              ),
            );
          }
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.lavLightBorder),
            boxShadow: [
              BoxShadow(
                color: AppTheme.lavLightPrimary.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.lavLightMid,
                          AppTheme.lavLightPrimary,
                        ],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        (doctor['name'] as String? ?? 'D')[0].toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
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
                          'Dr. ${doctor['name'] ?? 'Unknown'}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppTheme.lavLightText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          doctor['specialization'] ?? 'General Physician',
                          style: const TextStyle(
                            color: AppTheme.lavLightTextTertiary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    widget.isBookingMode
                        ? Icons.calendar_month_rounded
                        : Icons.chat_bubble_outline_rounded,
                    color: AppTheme.lavLightPrimary,
                  ),
                ],
              ),
              if (widget.isBookingMode && slotCount > 0) ...[
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.event_available,
                          size: 16,
                          color: Colors.green.shade600,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$slotCount Available Slots',
                          style: TextStyle(
                            color: Colors.green.shade700,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    GestureDetector(
                      onTap: () async {
                        if (quickBookSlot == null) return;
                        final health = Provider.of<HealthProvider>(
                          context,
                          listen: false,
                        );
                        try {
                          final slotData =
                              quickBookSlot.data() as Map<String, dynamic>;
                          await health.bookAppointment(
                            slotId: quickBookSlot.id,
                            doctorId: doctor['uid'] ?? doctor['id'],
                            doctorName: doctor['name'],
                            hospitalId:
                                slotData['hospitalId'] ??
                                _selectedHospital ??
                                'unknown',
                            hospitalName:
                                slotData['hospitalName'] ??
                                'Associated Hospital',
                            slot: DateTime.parse(slotData['dateTime']),
                            force: true, // Irrespective of availability
                          );
                          if (!context.mounted) return;
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Appointment Booked Successfully!',
                                ),
                                backgroundColor: Colors.green,
                              ),
                            );
                            Navigator.of(
                              context,
                            ).popUntil((route) => route.isFirst);
                          }
                        } catch (e) {
                          if (!context.mounted) return;
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Booking Failed: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.lavLightPrimary.withValues(
                            alpha: 0.1,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'BOOK NOW',
                          style: TextStyle(
                            color: AppTheme.lavLightPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
