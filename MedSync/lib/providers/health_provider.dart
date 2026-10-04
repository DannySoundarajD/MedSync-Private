import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/patient_model.dart';
import '../models/hospital_model.dart';
import '../services/ai_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HealthProvider with ChangeNotifier {
  final AIService _aiService = AIService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  PatientDetails? _currentPatient;
  List<HospitalInfo> _hospitals = [];
  bool _isLoading = false;
  bool _isEmergencyMode = false;

  PatientDetails? get currentPatient => _currentPatient;
  List<HospitalInfo> get hospitals => _hospitals;
  bool get isLoading => _isLoading;
  bool get isEmergencyMode => _isEmergencyMode;
  String _activeOutbreakMode = 'None';
  String get activeOutbreakMode => _activeOutbreakMode;

  Future<void> fetchHospitals() async {
    _isLoading = true;
    notifyListeners();
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'hospital')
          .get();

      _hospitals = snapshot.docs.map((doc) {
        final data = doc.data();
        final capacity = data['capacity'] as Map<String, dynamic>? ?? {};
        return HospitalInfo(
          id: doc.id,
          name: data['name'] ?? 'Unknown Hospital',
          location:
              (data['address'] as Map<String, dynamic>?)?['city'] ??
              'Unknown Location',
          availableBeds: int.tryParse(capacity['beds']?.toString() ?? '0') ?? 0,
          totalBeds: int.tryParse(capacity['beds']?.toString() ?? '0') ?? 0,
          freeDoctors:
              int.tryParse(capacity['doctors']?.toString() ?? '0') ?? 0,
          totalDoctors:
              int.tryParse(capacity['doctors']?.toString() ?? '0') ?? 0,
          estimatedWaitTime: const Duration(
            minutes: 15,
          ),
          icuAvailable:
              int.tryParse(
                data['facilities']?.contains('ICU') == true ? '1' : '0',
              ) ??
              0,
        );
      }).toList();
    } catch (e) {
      debugPrint('Error fetching hospitals: $e');
    }
    _isLoading = false;
    notifyListeners();
  }

  Stream<List<HospitalInfo>> getHospitalsStream() {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'hospital')
        .snapshots()
        .map(
          (snap) => snap.docs.map((doc) {
            final data = doc.data();
            final capacity = data['capacity'] as Map<String, dynamic>? ?? {};
            return HospitalInfo(
              id: doc.id,
              name: data['name'] ?? 'Unknown Hospital',
              location:
                  (data['address'] as Map<String, dynamic>?)?['city'] ??
                  'Unknown Location',
              availableBeds:
                  int.tryParse(capacity['beds']?.toString() ?? '0') ?? 0,
              totalBeds: int.tryParse(capacity['beds']?.toString() ?? '0') ?? 0,
              freeDoctors:
                  int.tryParse(capacity['doctors']?.toString() ?? '0') ?? 0,
              totalDoctors:
                  int.tryParse(capacity['doctors']?.toString() ?? '0') ?? 0,
              estimatedWaitTime: const Duration(minutes: 15),
              icuAvailable:
                  int.tryParse(
                    data['facilities']?.contains('ICU') == true ? '1' : '0',
                  ) ??
                  0,
            );
          }).toList(),
        );
  }

  Future<void> loadPatientData() async {
    final user = _auth.currentUser;
    debugPrint("DEBUG: health.loadPatientData called, user: ${user?.uid}");
    if (user != null) {
      final doc = await _firestore.collection('patients').doc(user.uid).get();
      if (doc.exists) {
        debugPrint("DEBUG: health.loadPatientData: Document found");
        _currentPatient = PatientDetails.fromJson(doc.data()!);
        debugPrint(
          "DEBUG: health.loadPatientData: _currentPatient set to ${_currentPatient?.name}",
        );
      } else {
        debugPrint("DEBUG: health.loadPatientData: Document NOT found! Clearing current patient.");
        _currentPatient = null;
      }
    } else {
      debugPrint("DEBUG: health.loadPatientData: User is null! Clearing current patient.");
      _currentPatient = null;
    }
    notifyListeners();
  }

  Future<void> registerPatient({
    required String name,
    required int age,
    required String symptoms,
    String history = '',
  }) async {
    _isLoading = true;
    notifyListeners();

    final user = _auth.currentUser;
    if (user == null) return;

    final analysis = await _aiService.analyzeSymptoms(
      symptoms: symptoms,
      age: age,
      history: history,
    );

    _currentPatient = PatientDetails(
      id: user.uid,
      name: name,
      age: age,
      symptoms: symptoms,
      history: history,
      analysis: analysis,
      registrationTime: DateTime.now(),
      tokenId: null,
    );

    await _firestore
        .collection('patients')
        .doc(user.uid)
        .set(_currentPatient!.toJson());

    _isLoading = false;
    notifyListeners();
  }

  Future<void> updateTriageResult(SymptomAnalysisResult analysis) async {
    final user = _auth.currentUser;
    debugPrint("DEBUG: health.updateTriageResult called, user: ${user?.uid}");
    if (user == null) {
      debugPrint("DEBUG: user is null in updateTriageResult!");
      return;
    }
    if (_currentPatient == null) {
      debugPrint("DEBUG: _currentPatient is null in updateTriageResult!");
      return;
    }

    _currentPatient = PatientDetails(
      id: _currentPatient!.id,
      name: _currentPatient!.name,
      age: _currentPatient!.age,
      symptoms: _currentPatient!.symptoms,
      history: _currentPatient!.history,
      analysis: analysis,
      registrationTime: _currentPatient!.registrationTime,
      assignedHospitalId: _currentPatient!.assignedHospitalId,
      tokenId: null,
    );

    debugPrint("DEBUG: Writing updated patient to Firestore...");
    await _firestore
        .collection('patients')
        .doc(user.uid)
        .set(_currentPatient!.toJson());
    debugPrint("DEBUG: Firestore write complete");
    notifyListeners();
  }

  void selectHospital(String hospitalId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    if (_currentPatient != null) {
      _currentPatient = PatientDetails(
        id: _currentPatient!.id,
        name: _currentPatient!.name,
        age: _currentPatient!.age,
        symptoms: _currentPatient!.symptoms,
        history: _currentPatient!.history,
        analysis: _currentPatient!.analysis,
        registrationTime: _currentPatient!.registrationTime,
        assignedHospitalId: hospitalId,
        tokenId: _currentPatient!.tokenId, // keep existing token if any
      );

      await _firestore.collection('patients').doc(user.uid).update({
        'assignedHospitalId': hospitalId,
      });

      notifyListeners();
    }
  }

  void toggleEmergencyMode() {
    _isEmergencyMode = !_isEmergencyMode;
    notifyListeners();
  }

  void setOutbreakMode(String mode) {
    _activeOutbreakMode = mode;
    notifyListeners();
  }

  Future<List<Map<String, dynamic>>> getFilteredDoctors(
    String specialization, {
    String? hospitalId,
  }) async {
    try {
      Query query = _firestore
          .collection('users')
          .where('role', isEqualTo: 'doctor');

      final snapshot = await query.get();

      final searchSpec = specialization.toLowerCase().trim();
      final aliases = _getSpecializationAliases(searchSpec);

      return snapshot.docs.map((doc) => doc.data() as Map<String, dynamic>).where((
        data,
      ) {
        final docSpec = (data['specialization'] as String? ?? '')
            .toLowerCase()
            .trim();
        final matchesSpec = docSpec == searchSpec || aliases.contains(docSpec) || (docSpec.isNotEmpty && searchSpec.contains(docSpec)) || (searchSpec.isNotEmpty && docSpec.contains(searchSpec)) || aliases.any((a) => a.isNotEmpty && (docSpec.contains(a) || a.contains(docSpec)));

        if (hospitalId != null) {
          final affiliated = data['affiliatedHospitals'] as List? ?? [];
          return matchesSpec && affiliated.contains(hospitalId);
        }

        return matchesSpec;
      }).toList();
    } catch (e) {
      debugPrint('Error filtering doctors: $e');
      return [];
    }
  }

  List<String> _getSpecializationAliases(String spec) {
    final lowerSpec = spec.toLowerCase();
    if (lowerSpec.contains('general physician') ||
        lowerSpec.contains('gp') ||
        lowerSpec.contains('physician') ||
        lowerSpec.contains('physicain')) {
      return [
        'general physician',
        'general medicine',
        'gp',
        'internal medicine',
        'physician',
        'general physicain',
      ];
    }
    if (lowerSpec.contains('cardiologist') ||
        lowerSpec.contains('cardiology')) {
      return ['cardiology', 'heart specialist', 'cardiologist'];
    }
    if (lowerSpec.contains('dermatologist')) {
      return ['dermatology', 'skin specialist', 'dermatologist'];
    }
    if (lowerSpec.contains('ent') ||
        lowerSpec.contains('ear') ||
        lowerSpec.contains('nose') ||
        lowerSpec.contains('throat') ||
        lowerSpec.contains('otolaryng')) {
      return [
        'ent',
        'ent specialist',
        'ent doctor',
        'ear nose throat',
        'ear, nose and throat',
        'ear nose and throat',
        'otolaryngologist',
        'otolaryngology',
        'otologist',
      ];
    }
    if (lowerSpec.contains('ortho')) {
      return ['orthopedic', 'orthopedics', 'orthopedist', 'ortho', 'bone specialist'];
    }
    if (lowerSpec.contains('pediatric') || lowerSpec.contains('paediatric')) {
      return ['pediatrician', 'pediatrics', 'paediatrics', 'paediatrician', 'child specialist'];
    }
    if (lowerSpec.contains('gynec') || lowerSpec.contains('gynaec') || lowerSpec.contains('ob-gyn') || lowerSpec.contains('obstetric')) {
      return ['gynecologist', 'gynecology', 'gynaecologist', 'gynaecology', 'ob-gyn', 'obstetrics'];
    }
    if (lowerSpec.contains('neuro')) {
      return ['neurologist', 'neurology', 'neuro', 'neuro specialist', 'neurosurgeon'];
    }
    if (lowerSpec.contains('psych') || lowerSpec.contains('mental')) {
      return ['psychiatrist', 'psychiatry', 'mental health', 'psychologist'];
    }
    if (lowerSpec.contains('dent')) {
      return ['dentist', 'dental', 'dental surgeon', 'orthodontist'];
    }
    if (lowerSpec.contains('ophthalm') || lowerSpec.contains('eye')) {
      return ['ophthalmologist', 'ophthalmology', 'eye specialist', 'eye doctor'];
    }
    if (lowerSpec.contains('uro')) {
      return ['urologist', 'urology'];
    }
    if (lowerSpec.contains('onco') || lowerSpec.contains('cancer')) {
      return ['oncologist', 'oncology', 'cancer specialist'];
    }
    return [lowerSpec];
  }

  /// Books an appointment for the current patient.
  /// Protected against double-taps (isLoading guard) and
  /// duplicate bookings (Firestore existence check before write).
  Future<void> bookAppointment({
    required String slotId,
    required String doctorId,
    required String doctorName,
    required String hospitalId,
    required String hospitalName,
    required DateTime slot,
    bool force = false,
  }) async {
    // Prevent double-taps: if already in progress, ignore subsequent calls
    if (_isLoading) return;
    _isLoading = true;
    notifyListeners();

    try {
      final user = _auth.currentUser;
      if (user == null) return;

      if (_currentPatient == null) {
        debugPrint(
          "DEBUG: _currentPatient is null in bookAppointment, attempting to load...",
        );
        await loadPatientData();
      }

      if (_currentPatient == null) {
        debugPrint("DEBUG: _currentPatient still null after load attempt!");
        throw Exception(
          "Please complete your medical profile/registration first.",
        );
      }

      // Duplicate booking guard: prevent booking the same slot twice
      final existingCheck = await _firestore
          .collection('appointments')
          .where('patientId', isEqualTo: user.uid)
          .where('slotId', isEqualTo: slotId)
          .limit(1)
          .get();
      if (existingCheck.docs.isNotEmpty) {
        throw Exception("You have already booked this slot.");
      }

      // Check capacity before booking
      final sessionDoc = await _firestore.collection('slots').doc(slotId).get();
      if (!sessionDoc.exists) throw Exception("Session not found");

      final data = sessionDoc.data()!;
      final bookedCount = data['bookedCount'] ?? 0;
      final totalCapacity = data['totalCapacity'] ?? 0;

      if (!force && bookedCount >= totalCapacity) {
        debugPrint('Session is full');
        throw Exception("Session is full");
      }

      final aiSuggestion = await _aiService.getConsultationSuggestion(
        symptoms: _currentPatient!.symptoms,
        history: _currentPatient!.history,
        age: _currentPatient!.age,
      );

      final appointmentId = const Uuid().v4();
      final appointmentData = {
        'id': appointmentId,
        'patientId': user.uid,
        'patientName': _currentPatient!.name,
        'patientAge': _currentPatient!.age,
        'patientSymptoms': _currentPatient!.symptoms,
        'patientHistory': _currentPatient!.history,
        'doctorId': doctorId,
        'doctorName': doctorName,
        'hospitalId': hospitalId,
        'hospitalName': hospitalName,
        'slotId': slotId,
        'time': slot.toIso8601String(),
        'endTime': data['endTime'] ?? data['dateTime'],
        'status': 'awaiting_review',
        'ai_remedy': aiSuggestion['remedy'],
        'ai_medicine': aiSuggestion['medicine'],
        'triage_report':
            _currentPatient!.analysis?.triageReport ??
            _currentPatient!.analysis?.meaning ??
            'Standard triage completion.',
        'priority': _currentPatient!.analysis?.priority.name ?? 'Green',
        'doctor_opinion': '',
        'createdAt': FieldValue.serverTimestamp(),
      };

      final batch = _firestore.batch();
      batch.set(
        _firestore.collection('appointments').doc(appointmentId),
        appointmentData,
      );
      batch.update(_firestore.collection('slots').doc(slotId), {
        'bookedCount': FieldValue.increment(1),
        'isAvailable': force ? true : (bookedCount + 1) < totalCapacity,
      });

      await batch.commit();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> createSlot({
    required String doctorId,
    required String doctorName,
    required String hospitalId,
    required String hospitalName,
    required DateTime date,
    required TimeOfDay startTime,
    required TimeOfDay endTime,
    required int capacity,
    String? specialization,
    String slotType = 'OPD',
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final startDateTime = DateTime(
        date.year,
        date.month,
        date.day,
        startTime.hour,
        startTime.minute,
      );
      final endDateTime = DateTime(
        date.year,
        date.month,
        date.day,
        endTime.hour,
        endTime.minute,
      );

      final slotId = const Uuid().v4();
      final slotData = {
        'id': slotId,
        'doctorId': doctorId,
        'doctorName': doctorName,
        'doctorSpecialization': specialization,
        'hospitalId': hospitalId,
        'hospitalName': hospitalName,
        'dateTime': startDateTime.toIso8601String(),
        'startTime': startDateTime.toIso8601String(),
        'endTime': endDateTime.toIso8601String(),
        'totalCapacity': capacity,
        'bookedCount': 0,
        'isAvailable': true,
        'slotType': slotType,
        'assignmentStatus': 'pending_doctor',
        'createdAt': FieldValue.serverTimestamp(),
      };

      await _firestore.collection('slots').doc(slotId).set(slotData);
    } catch (e) {
      debugPrint('Error creating session: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> approveSlot(String slotId) async {
    try {
      await _firestore.collection('slots').doc(slotId).update({
        'assignmentStatus': 'approved',
      });
      notifyListeners();
    } catch (e) {
      debugPrint('Error approving slot: $e');
    }
  }

  Future<void> updateSlot({
    required String slotId,
    required int capacity,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    try {
      await _firestore.collection('slots').doc(slotId).update({
        'totalCapacity': capacity,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime.toIso8601String(),
        'dateTime': startTime.toIso8601String(),
      });
      notifyListeners();
    } catch (e) {
      debugPrint('Error updating slot: $e');
    }
  }

  Future<void> deleteSlot(String slotId) async {
    try {
      await _firestore.collection('slots').doc(slotId).delete();
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting slot: $e');
    }
  }

  Future<void> rejectSlot(String slotId) async {
    try {
      await _firestore.collection('slots').doc(slotId).update({
        'assignmentStatus': 'rejected',
        'isAvailable': false,
      });
      notifyListeners();
    } catch (e) {
      debugPrint('Error rejecting slot: $e');
    }
  }

  Future<void> swapAppointmentDoctor({
    required String appointmentId,
    required String newDoctorId,
    required String newDoctorName,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      await _firestore.collection('appointments').doc(appointmentId).update({
        'doctorId': newDoctorId,
        'doctorName': newDoctorName,
      });
    } catch (e) {
      debugPrint('Error swapping doctor: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<List<Map<String, dynamic>>> getAvailableSlots({
    required String doctorId,
    String? hospitalId,
  }) async {
    try {
      Query query = _firestore
          .collection('slots')
          .where('doctorId', isEqualTo: doctorId);

      if (hospitalId != null && hospitalId.isNotEmpty) {
        query = query.where('hospitalId', isEqualTo: hospitalId);
      }

      final snapshot = await query.get();

      final now = DateTime.now();
      final slots = snapshot.docs
          .map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            data['id'] = doc.id;
            return data;
          })
          .where((data) {
            final isApproved = data['assignmentStatus'] == 'approved';
            if (!isApproved) return false;

            try {
              final String endStr = data['endTime'] ?? data['dateTime'];
              final endDt = DateTime.parse(endStr);
              return endDt.isAfter(now);
            } catch (e) {
              return false;
            }
          })
          .toList();

      slots.sort(
        (a, b) => (a['dateTime'] as String).compareTo(b['dateTime'] as String),
      );

      return slots;
    } catch (e) {
      debugPrint('Error fetching slots: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getDoctorsByIds(List<String> ids) async {
    if (ids.isEmpty) return [];

    try {
      List<List<String>> chunks = [];
      for (var i = 0; i < ids.length; i += 10) {
        chunks.add(ids.sublist(i, i + 10 > ids.length ? ids.length : i + 10));
      }

      List<Map<String, dynamic>> allDoctors = [];
      for (var chunk in chunks) {
        final snapshot = await _firestore
            .collection('users')
            .where(FieldPath.documentId, whereIn: chunk)
            .get();
        allDoctors.addAll(snapshot.docs.map((doc) => doc.data()));
      }
      return allDoctors;
    } catch (e) {
      debugPrint('Error fetching doctors by IDs: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> getHospitalStats(String hospitalId) async {
    try {
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);

      final appointmentsSnapshot = await _firestore
          .collection('appointments')
          .where('hospitalId', isEqualTo: hospitalId)
          .where(
            'createdAt',
            isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart),
          )
          .get();

      final allToday = appointmentsSnapshot.docs.length;
      final waiting = appointmentsSnapshot.docs
          .where((doc) => doc.get('status') == 'awaiting_review')
          .length;
      final confirmed = appointmentsSnapshot.docs
          .where((doc) => doc.get('status') == 'confirmed')
          .length;

      final emergencies = appointmentsSnapshot.docs.where((doc) {
        final data = doc.data();
        final priority = data['priority']?.toString().toLowerCase() ?? '';
        return priority.contains('red') || priority.contains('high');
      }).length;

      final slotsSnapshot = await _firestore
          .collection('slots')
          .where('hospitalId', isEqualTo: hospitalId)
          .where(
            'dateTime',
            isGreaterThanOrEqualTo: todayStart.toIso8601String(),
          )
          .get();

      final activeDoctorIds = slotsSnapshot.docs
          .map((doc) => doc.get('doctorId'))
          .toSet();

      final hospitalDoc = await _firestore
          .collection('users')
          .doc(hospitalId)
          .get();
      final hospData = hospitalDoc.data() ?? {};
      final totalBeds =
          int.tryParse(hospData['capacity']?['beds']?.toString() ?? '0') ?? 0;

      String status = 'Normal';
      Color statusColor = Colors.greenAccent;
      if (waiting > 10) {
        status = 'Busy';
        statusColor = Colors.orangeAccent;
      }
      if (waiting > 20 || _isEmergencyMode) {
        status = 'Overloaded';
        statusColor = Colors.redAccent;
      }

      return {
        'totalPatients': allToday,
        'waitingNow': waiting + confirmed,
        'activeDoctors': activeDoctorIds.length,
        'availableBeds': totalBeds,
        'appointments': allToday,
        'emergencies': emergencies,
        'status': status,
        'statusColor': statusColor,
      };
    } catch (e) {
      debugPrint('Error getting hospital stats: $e');
      return {
        'totalPatients': 0,
        'waitingNow': 0,
        'activeDoctors': 0,
        'availableBeds': 0,
        'appointments': 0,
        'emergencies': 0,
        'status': 'Error',
        'statusColor': Colors.grey,
      };
    }
  }
}
