export enum UserRole {
  patient = "patient",
  doctor = "doctor",
  hospital = "hospital"
}

export interface MedSyncUser {
  uid: string;
  accountId?: string;
  email: string;
  name: string;
  role: UserRole;

  // Basic common fields
  phone?: string;
  address?: Record<string, any>;

  // Patient Specific
  dob?: string;
  gender?: string;
  conditions?: string[];
  emergencyContact?: Record<string, any>;
  whatsappEnabled?: boolean;

  // Doctor Specific
  degree?: string;
  specialization?: string;
  experience?: string;
  licenseNo?: string;
  affiliatedHospitals?: string[];
  consultationTypes?: string[];
  availability?: Array<Record<string, any>>;

  // Hospital Specific
  regNo?: string;
  hospitalType?: string;
  facilities?: string[];
  adminInfo?: Record<string, any>;
  capacity?: Record<string, any>;
  website?: string;
  relatedDoctorIds?: string[];
  resources?: Record<string, any>;

  // Active Management (Doctors/Staff)
  department?: string;
  status?: string;
  performance?: Record<string, any>;
}
