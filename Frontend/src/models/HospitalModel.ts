export interface HospitalInfo {
  id: string;
  name: string;
  location: string;
  availableBeds: number;
  totalBeds: number;
  freeDoctors: number;
  totalDoctors: number;
  estimatedWaitTime?: number; // In minutes
  icuAvailable: number;
}
