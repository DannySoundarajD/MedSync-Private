import React, { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { firestoreService, Appointment } from '../../services/firestoreService';
import { Search, Activity, AlertCircle } from 'lucide-react';
import './Doctor.css';

export const DoctorClinicalPatientListScreen: React.FC = () => {
  const { currentUser } = useAuth();
  const navigate = useNavigate();
  const [patients, setPatients] = useState<Appointment[]>([]);
  const [filtered, setFiltered] = useState<Appointment[]>([]);
  const [search, setSearch] = useState('');
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (!currentUser?.uid) return;
    const unsub = firestoreService.getDoctorPatients(currentUser.uid, (data) => {
      setPatients(data);
      setFiltered(data);
      setLoading(false);
    });
    return () => unsub();
  }, [currentUser]);

  useEffect(() => {
    if (!search.trim()) {
      setFiltered(patients);
    } else {
      const q = search.toLowerCase();
      setFiltered(patients.filter(p =>
        p.patientName?.toLowerCase().includes(q) ||
        p.patientId?.toLowerCase().includes(q)
      ));
    }
  }, [search, patients]);

  if (loading) return <div className="screen-placeholder">Loading patients...</div>;

  return (
    <div className="doctor-dashboard fade-in">
      <div className="page-header">
        <h1>Patient Directory</h1>
        <p>{patients.length} patient{patients.length !== 1 ? 's' : ''} on record</p>
      </div>

      <div className="search-bar">
        <Search size={18} color="#888" />
        <input
          type="text"
          placeholder="Search patients by name or ID..."
          value={search}
          onChange={e => setSearch(e.target.value)}
        />
      </div>

      <div className="patient-list">
        {filtered.length === 0 ? (
          <div className="empty-state" style={{ padding: '3rem', textAlign: 'center', color: '#888' }}>
            <AlertCircle size={40} style={{ marginBottom: '1rem', opacity: 0.4 }} />
            <p>{search ? 'No patients match your search.' : 'No patients yet.'}</p>
          </div>
        ) : (
          filtered.map(patient => (
            <div key={patient.id} className="patient-card" onClick={() => navigate(`/review/${patient.id}`)}>
              <div className="avatar-large">{patient.patientName?.charAt(0) || 'P'}</div>
              <div className="patient-info">
                <h3>{patient.patientName}</h3>
                <p>Age: {patient.patientAge || 'N/A'} • Last visit: {patient.date}</p>
                <div className="status">
                  <Activity size={14} color="#10b981" />
                  <span style={{ marginLeft: '4px' }}>
                    Priority: <span className={`priority-badge ${patient.priority}`}>{patient.priority}</span>
                  </span>
                </div>
              </div>
              <button className="btn-secondary">View Records</button>
            </div>
          ))
        )}
      </div>
    </div>
  );
};
