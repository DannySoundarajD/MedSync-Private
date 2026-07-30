import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { useHealth } from '../../contexts/HealthContext';
import { authService } from '../../services/authService';
import { MedSyncUser } from '../../models/UserModel';
import { Star, MapPin, Activity, Users } from 'lucide-react';
import './Patient.css';

export const DoctorListScreen: React.FC = () => {
  const { currentPatient } = useHealth();
  const navigate           = useNavigate();
  const [doctors, setDoctors] = useState<MedSyncUser[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    authService.getAllDoctors().then(all => {
      const specialist = currentPatient?.analysis?.specialist?.toLowerCase();
      if (specialist && specialist !== 'general physician') {
        setDoctors([...all].sort((a, b) => {
          const am = a.specialization?.toLowerCase() === specialist ? 1 : 0;
          const bm = b.specialization?.toLowerCase() === specialist ? 1 : 0;
          return bm - am;
        }));
      } else {
        setDoctors(all);
      }
      setLoading(false);
    });
  }, [currentPatient]);

  if (loading) {
    return (
      <div className="loading-screen fade-in">
        <div className="spinner" style={{ width: 32, height: 32, borderWidth: 3 }} />
        <p>Finding doctors…</p>
      </div>
    );
  }

  return (
    <div className="list-page fade-in">
      <div className="list-page-header">
        <h1 className="list-page-title">Find a Doctor</h1>
        {currentPatient?.analysis?.specialist
          ? <p className="list-page-sub">AI recommendation: <strong>{currentPatient.analysis.specialist}</strong></p>
          : <p className="list-page-sub">Browse all available specialists on the MedSync network</p>
        }
      </div>

      {doctors.length === 0 ? (
        <div className="loading-screen">
          <Users size={40} style={{ color: 'var(--text-muted)' }} />
          <p>No doctors found on the network yet.</p>
        </div>
      ) : (
        <div className="doctor-grid">
          {doctors.map(doc => (
            <div key={doc.uid} className="doctor-card">
              <div className="doctor-card-top">
                <div className="doctor-avatar">{doc.name.charAt(0).toUpperCase()}</div>
                <div>
                  <div className="doctor-card-name">Dr. {doc.name}</div>
                  <span className="doctor-card-spec">{doc.specialization || 'General Practice'}</span>
                </div>
              </div>

              <div className="doctor-card-body">
                <div className="doctor-card-stat">
                  <Activity size={15} />
                  <span>{doc.experience || '5'}+ Years Experience</span>
                </div>
                <div className="doctor-card-stat">
                  <MapPin size={15} />
                  <span>{doc.affiliatedHospitals?.length || 0} Affiliated Hospitals</span>
                </div>
                <div className="doctor-card-stat">
                  <Star size={15} style={{ color: '#f59e0b' }} />
                  <span>4.8 · 120 reviews</span>
                </div>
              </div>

              <div className="doctor-card-foot">
                <button
                  className="btn btn-primary btn-full"
                  onClick={() => navigate(`/book/${doc.uid}`)}
                >
                  Book Appointment
                </button>
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
};
