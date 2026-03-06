class HospitalInfo {
  final String id;
  final String name;
  final String location;
  final int availableBeds;
  final int totalBeds;
  final int freeDoctors;
  final int totalDoctors;
  final Duration estimatedWaitTime;
  final int icuAvailable;
  final bool isEmergencyMode;

  HospitalInfo({
    required this.id,
    required this.name,
    required this.location,
    required this.availableBeds,
    required this.totalBeds,
    required this.freeDoctors,
    required this.totalDoctors,
    required this.estimatedWaitTime,
    required this.icuAvailable,
    this.isEmergencyMode = false,
  });

  String get waitTimeFormatted {
    if (estimatedWaitTime.inHours > 0) {
      return '${estimatedWaitTime.inHours} hrs ${estimatedWaitTime.inMinutes % 60} min';
    }
    return '${estimatedWaitTime.inMinutes} min';
  }
}
