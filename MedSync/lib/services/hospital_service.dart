import '../models/hospital_model.dart';

class MockHospitalService {
  final List<HospitalInfo> _hospitals = [
    HospitalInfo(
      id: 'H1',
      name: 'City General Hospital',
      location: 'Downtown',
      availableBeds: 12,
      totalBeds: 100,
      freeDoctors: 5,
      totalDoctors: 40,
      estimatedWaitTime: const Duration(minutes: 20),
      icuAvailable: 2,
    ),
    HospitalInfo(
      id: 'H2',
      name: 'Sunrise Medical Center',
      location: 'Suburbs',
      availableBeds: 3,
      totalBeds: 80,
      freeDoctors: 1,
      totalDoctors: 30,
      estimatedWaitTime: const Duration(hours: 2),
      icuAvailable: 0,
    ),
    HospitalInfo(
      id: 'H3',
      name: 'Metropolitan Hospital',
      location: 'Midtown',
      availableBeds: 25,
      totalBeds: 150,
      freeDoctors: 12,
      totalDoctors: 60,
      estimatedWaitTime: const Duration(minutes: 15),
      icuAvailable: 8,
    ),
  ];

  Future<List<HospitalInfo>> getHospitals() async {
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 800));
    return _hospitals;
  }

  Future<void> updateHospitalStatus(
    String hospitalId, {
    int? bedsChange,
    bool? docBusy,
  }) async {
    final index = _hospitals.indexWhere((h) => h.id == hospitalId);
    if (index != -1) {
      // Logic to mutate data for simulation
    }
  }
}
