enum PriorityLevel { Red, Yellow, Green }

class SymptomAnalysisResult {
  final PriorityLevel priority;
  final String meaning;
  final String recommendation;
  final String suggestion; // Home care, Clinic, or Hospital
  final String specialization;
  final String? triageReport;

  SymptomAnalysisResult({
    required this.priority,
    required this.meaning,
    required this.recommendation,
    required this.suggestion,
    required this.specialization,
    this.triageReport,
  });

  factory SymptomAnalysisResult.fromJson(Map<String, dynamic> json) {
    return SymptomAnalysisResult(
      priority: _parsePriority(json['priority']),
      meaning: json['meaning'] ?? '',
      recommendation: json['recommendation'] ?? '',
      suggestion: json['suggestion'] ?? '',
      specialization: json['specialization'] ?? 'General Physician',
      triageReport: json['triageReport'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'priority': priority.name,
      'meaning': meaning,
      'recommendation': recommendation,
      'suggestion': suggestion,
      'specialization': specialization,
      'triageReport': triageReport,
    };
  }

  static PriorityLevel _parsePriority(String? p) {
    switch (p?.toLowerCase()) {
      case 'red':
        return PriorityLevel.Red;
      case 'yellow':
        return PriorityLevel.Yellow;
      case 'green':
      default:
        return PriorityLevel.Green;
    }
  }
}

class PatientDetails {
  final String id;
  final String name;
  final int age;
  final String symptoms;
  final String history;
  final SymptomAnalysisResult? analysis;
  final DateTime registrationTime;
  final String? tokenId;
  final String? assignedHospitalId;

  PatientDetails({
    required this.id,
    required this.name,
    required this.age,
    required this.symptoms,
    this.history = '',
    this.analysis,
    required this.registrationTime,
    this.tokenId,
    this.assignedHospitalId,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'age': age,
      'symptoms': symptoms,
      'history': history,
      'analysis': analysis?.toJson(),
      'registrationTime': registrationTime.toIso8601String(),
      'tokenId': tokenId,
      'assignedHospitalId': assignedHospitalId,
    };
  }

  factory PatientDetails.fromJson(Map<String, dynamic> json) {
    return PatientDetails(
      id: json['id'] ?? '',
      name: json['name'] ?? 'Unknown',
      age: json['age'] ?? 0,
      symptoms: json['symptoms'] ?? '',
      history: json['history'] ?? '',
      analysis: json['analysis'] != null ? SymptomAnalysisResult.fromJson(json['analysis']) : null,
      registrationTime: json['registrationTime'] != null 
          ? DateTime.parse(json['registrationTime']) 
          : DateTime.now(),
      tokenId: json['tokenId'],
      assignedHospitalId: json['assignedHospitalId'],
    );
  }
}
