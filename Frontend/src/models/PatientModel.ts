export enum PriorityLevel {
  red = 'red',
  yellow = 'yellow',
  green = 'green'
}

export interface SymptomAnalysisResult {
  priority: PriorityLevel;
  meaning: string;
  specialist: string;
  remedy?: string;
  recommendation?: string;
  suggestion?: string;
  triageReport?: string;
}

export interface PatientDetails {
  id: string;
  name: string;
  age: number;
  symptoms: string;
  history?: string;
  analysis?: SymptomAnalysisResult;
  registrationTime: Date | string;
  assignedHospitalId?: string;
  tokenId?: string;
}
