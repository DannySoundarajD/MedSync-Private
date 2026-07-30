import React, { createContext, useContext, useState, useEffect } from 'react';
import { PatientDetails } from '../models/PatientModel';
import { HospitalInfo } from '../models/HospitalModel';
import { healthService } from '../services/healthService';
import { useAuth } from './AuthContext';

interface HealthContextType {
  currentPatient: PatientDetails | null;
  hospitals: HospitalInfo[];
  isLoading: boolean;
  isEmergencyMode: boolean;
  loadPatientData: () => Promise<void>;
  fetchHospitals: () => Promise<void>;
  toggleEmergencyMode: () => void;
}

const HealthContext = createContext<HealthContextType | undefined>(undefined);

export const HealthProvider: React.FC<{children: React.ReactNode}> = ({ children }) => {
  const [currentPatient, setCurrentPatient] = useState<PatientDetails | null>(null);
  const [hospitals, setHospitals] = useState<HospitalInfo[]>([]);
  const [isLoading, setIsLoading] = useState(false);
  const [isEmergencyMode, setIsEmergencyMode] = useState(false);
  
  const { currentUser } = useAuth();

  const loadPatientData = async () => {
    if (!currentUser) return;
    setIsLoading(true);
    try {
      const data = await healthService.loadPatientData();
      setCurrentPatient(data);
    } catch (e) {
      console.error(e);
    } finally {
      setIsLoading(false);
    }
  };

  const fetchHospitals = async () => {
    setIsLoading(true);
    try {
      const data = await healthService.fetchHospitals();
      setHospitals(data);
    } catch (e) {
      console.error(e);
    } finally {
      setIsLoading(false);
    }
  };

  useEffect(() => {
    if (currentUser) {
      loadPatientData();
    } else {
      setCurrentPatient(null);
    }
  }, [currentUser]);

  const toggleEmergencyMode = () => {
    setIsEmergencyMode(prev => !prev);
  };

  return (
    <HealthContext.Provider value={{
      currentPatient,
      hospitals,
      isLoading,
      isEmergencyMode,
      loadPatientData,
      fetchHospitals,
      toggleEmergencyMode
    }}>
      {children}
    </HealthContext.Provider>
  );
};

export const useHealth = () => {
  const context = useContext(HealthContext);
  if (context === undefined) {
    throw new Error('useHealth must be used within a HealthProvider');
  }
  return context;
};
