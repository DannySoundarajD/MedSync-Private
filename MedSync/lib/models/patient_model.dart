enum PriorityLevel { red, yellow, green }

/// Handles 02-03-2006 (MM-dd-yyyy), 03-02-2006 (dd-MM-yyyy), 2006-03-02 (yyyy-MM-dd)
DateTime? _parseDob(String raw) {
  final s = raw.trim();
  final parts = s.split(RegExp(r'[-/.]'));
  if (parts.length != 3) return null;

  int? a = int.tryParse(parts[0]);
  int? b = int.tryParse(parts[1]);
  int? c = int.tryParse(parts[2]);
  if (a == null || b == null || c == null) return null;

  int year, month, day;
  // If first part is 4 digits -> yyyy-MM-dd
  if (a > 31) {
    year = a; month = b; day = c;
  }
  // If last part is 4 digits -> MM-dd-yyyy or dd-MM-yyyy
  else if (c > 31) {
    year = c;
    // If first > 12, must be dd-MM-yyyy
    if (a > 12) {
      day = a; month = b;
    } else {
      // Ambiguous: prefer MM-dd-yyyy (US style) as default, user says 02-03-2006 = Mar 2
      month = a; day = b;
    }
  } else {
    return null;
  }

  try {
    return DateTime(year, month, day);
  } catch (_) {
    return null;
  }
}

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
        return PriorityLevel.red;
      case 'yellow':
        return PriorityLevel.yellow;
      case 'green':
        return PriorityLevel.green;
      default:
        return PriorityLevel.green;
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
    int age = 0;
    if (json['age'] != null && (json['age'] as int) > 0) {
      age = json['age'] as int;
    } else if (json['dob'] != null && (json['dob'] as String).isNotEmpty) {
      final dob = _parseDob(json['dob'] as String);
      if (dob != null) {
        final now = DateTime.now();
        int calc = now.year - dob.year;
        if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) {
          calc--;
        }
        age = calc > 0 ? calc : 0;
      }
    }

    return PatientDetails(
      id: json['id'] ?? '',
      name: json['name'] ?? 'Unknown',
      age: age,
      symptoms: json['symptoms'] ?? '',
      history: json['history'] ?? '',
      analysis: json['analysis'] != null
          ? SymptomAnalysisResult.fromJson(json['analysis'])
          : null,
      registrationTime: json['registrationTime'] != null
          ? DateTime.parse(json['registrationTime'])
          : DateTime.now(),
      tokenId: json['tokenId'],
      assignedHospitalId: json['assignedHospitalId'],
    );
  }
}
