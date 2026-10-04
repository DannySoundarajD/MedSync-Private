enum UserRole { patient, doctor, hospital }

class MedSyncUser {
  final String uid;
  final String? accountId; // Explicit Account ID (Patient ID)
  final String email;
  final String name;
  final UserRole role;

  // Basic common fields
  final String? phone;
  final Map<String, dynamic>? address;

  // Patient Specific
  final String? dob;
  final String? gender;
  final List<String>? conditions;
  final Map<String, dynamic>? emergencyContact;
  final bool? whatsappEnabled;

  // Doctor Specific
  final String? degree;
  final String? specialization;
  final String? experience;
  final String? licenseNo;
  final List<String>? affiliatedHospitals;
  final List<String>? consultationTypes;
  final List<Map<String, dynamic>>? availability;

  // Hospital Specific
  final String? regNo;
  final String? hospitalType;
  final List<String>? facilities;
  final Map<String, dynamic>? adminInfo;
  final Map<String, dynamic>? capacity;
  final String? website;
  final List<String>? relatedDoctorIds;
  final Map<String, dynamic>? resources; // Beds, Equipment, Staff

  // Active Management (Doctors/Staff)
  final String? department;
  final String? status; // Online, Offline, Leave
  final bool? isActive; // Accepts SOS emergencies
  final Map<String, dynamic>? location; // For geoflutterfire_plus (geohash & geopoint)
  final Map<String, dynamic>? performance;

  MedSyncUser({
    required this.uid,
    this.accountId,
    required this.email,
    required this.name,
    required this.role,
    this.phone,
    this.address,
    this.dob,
    this.gender,
    this.conditions,
    this.emergencyContact,
    this.whatsappEnabled,
    this.degree,
    this.specialization,
    this.experience,
    this.licenseNo,
    this.affiliatedHospitals,
    this.consultationTypes,
    this.availability,
    this.regNo,
    this.hospitalType,
    this.facilities,
    this.adminInfo,
    this.capacity,
    this.website,
    this.relatedDoctorIds,
    this.resources,
    this.department,
    this.status,
    this.isActive,
    this.location,
    this.performance,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'accountId': accountId ?? uid, // Ensure accountId is present
      'email': email,
      'name': name,
      'role': role.name,
      'phone': phone,
      'address': address,
      'dob': dob,
      'gender': gender,
      'conditions': conditions,
      'emergencyContact': emergencyContact,
      'whatsappEnabled': whatsappEnabled,
      'degree': degree,
      'specialization': specialization,
      'experience': experience,
      'licenseNo': licenseNo,
      'affiliatedHospitals': affiliatedHospitals,
      'consultationTypes': consultationTypes,
      'availability': availability,
      'regNo': regNo,
      'hospitalType': hospitalType,
      'facilities': facilities,
      'adminInfo': adminInfo,
      'capacity': capacity,
      'website': website,
      'relatedDoctorIds': relatedDoctorIds,
      'resources': resources,
      'department': department,
      'status': status,
      'isActive': isActive ?? false,
      'location': location,
      'performance': performance,
    };
  }

  factory MedSyncUser.fromMap(Map<String, dynamic> map) {
    return MedSyncUser(
      uid: map['uid'] ?? '',
      accountId: map['accountId'] ?? map['uid'],
      email: map['email'] ?? '',
      name: map['name'] ?? '',
      role: UserRole.values.firstWhere(
        (e) => e.name == (map['role'] ?? 'patient'),
        orElse: () => UserRole.patient,
      ),
      phone: map['phone'],
      address: map['address'],
      dob: map['dob'],
      gender: map['gender'],
      conditions: map['conditions'] != null
          ? List<String>.from(map['conditions'])
          : null,
      emergencyContact: map['emergencyContact'],
      whatsappEnabled: map['whatsappEnabled'],
      degree: map['degree'],
      specialization: map['specialization'],
      experience: map['experience'],
      licenseNo: map['licenseNo'],
      affiliatedHospitals: map['affiliatedHospitals'] != null
          ? List<String>.from(map['affiliatedHospitals'])
          : null,
      consultationTypes: map['consultationTypes'] != null
          ? List<String>.from(map['consultationTypes'])
          : null,
      availability: map['availability'] != null
          ? List<Map<String, dynamic>>.from(map['availability'])
          : null,
      regNo: map['regNo'],
      hospitalType: map['hospitalType'],
      facilities: map['facilities'] != null
          ? List<String>.from(map['facilities'])
          : null,
      adminInfo: map['adminInfo'],
      capacity: map['capacity'],
      website: map['website'],
      relatedDoctorIds: map['relatedDoctorIds'] != null
          ? List<String>.from(map['relatedDoctorIds'])
          : null,
      resources: map['resources'],
      department: map['department'],
      status: map['status'],
      isActive: map['isActive'],
      location: map['location'],
      performance: map['performance'],
    );
  }
}
