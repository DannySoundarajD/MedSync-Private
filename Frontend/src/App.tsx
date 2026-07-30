import { BrowserRouter as Router, Routes, Route, Navigate, Outlet } from 'react-router-dom';
import { AuthProvider, useAuth } from './contexts/AuthContext';
import { HealthProvider } from './contexts/HealthContext';
import { UserRole } from './models/UserModel';

import { LoginScreen } from './screens/auth/LoginScreen';
import { SignupScreen } from './screens/auth/SignupScreen';
import { MainShell } from './components/layout/MainShell';
import { ProfileScreen } from './screens/common/ProfileScreen';
import { EditProfileScreen } from './screens/common/EditProfileScreen';
import { ChatScreen } from './screens/common/ChatScreen';

import { PatientDashboardScreen } from './screens/patient/PatientDashboardScreen';
import { TriageChatScreen } from './screens/patient/TriageChatScreen';
import { AIChatScreen } from './screens/patient/AIChatScreen';
import { DoctorListScreen } from './screens/patient/DoctorListScreen';
import { SlotBookingScreen } from './screens/patient/SlotBookingScreen';
import { TokenConfirmationScreen } from './screens/patient/TokenConfirmationScreen';

import { DoctorDashboardScreen } from './screens/doctor/DoctorDashboardScreen';
import { DoctorSlotRequestsScreen } from './screens/doctor/DoctorSlotRequestsScreen';
import { DoctorClinicalPatientListScreen } from './screens/doctor/DoctorClinicalPatientListScreen';
import { DoctorMedicalReviewScreen } from './screens/doctor/DoctorMedicalReviewScreen';

import { HospitalDashboardScreen } from './screens/hospital/HospitalDashboardScreen';
import { HospitalSlotManagementScreen } from './screens/hospital/HospitalSlotManagementScreen';
import { ResourceManagementScreen } from './screens/hospital/ResourceManagementScreen';
import { ComplianceStatusScreen } from './screens/hospital/ComplianceStatusScreen';
import { HIPAADataEntryScreen } from './screens/hospital/HIPAADataEntryScreen';

import './index.css';

// Protected Route Wrapper
const ProtectedRoute = () => {
  const { currentUser, isLoading } = useAuth();
  
  if (isLoading) {
    return <div className="screen-placeholder" style={{margin: '5rem auto', maxWidth: '400px'}}>Loading MedSync...</div>;
  }
  
  return currentUser ? <MainShell /> : <Navigate to="/login" replace />;
};

const DashboardRouter = () => {
  const { currentUser } = useAuth();
  if (currentUser?.role === UserRole.patient) return <PatientDashboardScreen />;
  if (currentUser?.role === UserRole.doctor) return <DoctorDashboardScreen />;
  return <HospitalDashboardScreen />;
};

function AppRoutes() {
  return (
    <Router future={{ v7_startTransition: true, v7_relativeSplatPath: true }}>
      <Routes>
        <Route path="/" element={<Navigate to="/dashboard" replace />} />
        <Route path="/login" element={<LoginScreen />} />
        <Route path="/signup" element={<SignupScreen />} />
        
        <Route element={<ProtectedRoute />}>
          <Route path="/dashboard" element={<DashboardRouter />} />
          <Route path="/profile" element={<ProfileScreen />} />
          <Route path="/profile/edit" element={<EditProfileScreen />} />
          <Route path="/chat" element={<ChatScreen />} />
          
          {/* Patient Routes */}
          <Route path="/triage" element={<TriageChatScreen />} />
          <Route path="/ai-chat" element={<AIChatScreen />} />
          <Route path="/doctors" element={<DoctorListScreen />} />
          <Route path="/book/:doctorId" element={<SlotBookingScreen />} />
          <Route path="/confirmation/:tokenId" element={<TokenConfirmationScreen />} />
          
          {/* Doctor Routes */}
          <Route path="/requests" element={<DoctorSlotRequestsScreen />} />
          <Route path="/patients" element={<DoctorClinicalPatientListScreen />} />
          <Route path="/review/:appointmentId" element={<DoctorMedicalReviewScreen />} />
          <Route path="/schedule" element={<Navigate to="/requests" replace />} />

          {/* Hospital Routes */}
          <Route path="/slots" element={<HospitalSlotManagementScreen />} />
          <Route path="/resources" element={<ResourceManagementScreen />} />
          <Route path="/compliance" element={<ComplianceStatusScreen />} />
          <Route path="/hipaa-entry" element={<HIPAADataEntryScreen />} />
        </Route>
      </Routes>
    </Router>
  );
}

function App() {
  return (
    <AuthProvider>
      <HealthProvider>
        <AppRoutes />
      </HealthProvider>
    </AuthProvider>
  );
}

export default App;
