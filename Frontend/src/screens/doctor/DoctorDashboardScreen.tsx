import React, { useEffect, useState } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { useNavigate } from 'react-router-dom';
import { firestoreService, Appointment } from '../../services/firestoreService';
import { Calendar, CheckSquare, Users, Clock, ChevronRight, LayoutDashboard } from 'lucide-react';
import './Doctor.css';

export const DoctorDashboardScreen: React.FC = () => {
  const { currentUser }  = useAuth();
  const navigate         = useNavigate();
  const [todayAppts, setTodayAppts]   = useState<Appointment[]>([]);
  const [pendingCount, setPendingCount] = useState(0);
  const [totalPatients, setTotalPatients] = useState(0);

  useEffect(() => {
    if (!currentUser?.uid) return;

    const unsubAppts = firestoreService.getDoctorAppointments(currentUser.uid, appts =>
      setTodayAppts(appts)
    );
    const unsubRequests = firestoreService.getDoctorRequests(currentUser.uid, reqs =>
      setPendingCount(reqs.length)
    );
    const unsubPatients = firestoreService.getDoctorPatients(currentUser.uid, patients =>
      setTotalPatients(patients.length)
    );

    return () => { unsubAppts(); unsubRequests(); unsubPatients(); };
  }, [currentUser]);

  const today = new Date().toLocaleDateString('en-US', {
    weekday: 'long', month: 'long', day: 'numeric'
  });

  return (
    <div className="doctor-page fade-in">
      {/* Header */}
      <div style={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between', marginBottom: 'var(--s8)', gap: 'var(--s4)' }}>
        <div>
          <h1 style={{ fontFamily: 'var(--font-display)', fontSize: '1.625rem', fontWeight: 800, letterSpacing: '-.03em', marginBottom: 'var(--s1)' }}>
            Dr. {currentUser?.name.split(' ')[0]}'s Dashboard
          </h1>
          <p style={{ color: 'var(--text-secondary)', fontSize: '0.9375rem' }}>
            Overview of your schedule and patients
          </p>
        </div>
        <span style={{ fontSize: '0.875rem', color: 'var(--text-muted)', whiteSpace: 'nowrap' }}>{today}</span>
      </div>

      {/* Stats */}
      <div className="stats-row">
        <div className="stat-card" onClick={() => navigate('/schedule')}>
          <div className="stat-card-icon teal"><Calendar size={24} /></div>
          <div className="stat-card-body">
            <div className="stat-card-value">{todayAppts.length}</div>
            <div className="stat-card-label">Appointments</div>
          </div>
        </div>

        <div className="stat-card" onClick={() => navigate('/requests')}>
          <div className="stat-card-icon amber"><CheckSquare size={24} /></div>
          <div className="stat-card-body">
            <div className="stat-card-value">{pendingCount}</div>
            <div className="stat-card-label">Pending Requests</div>
          </div>
        </div>

        <div className="stat-card" onClick={() => navigate('/patients')}>
          <div className="stat-card-icon green"><Users size={24} /></div>
          <div className="stat-card-body">
            <div className="stat-card-value">{totalPatients}</div>
            <div className="stat-card-label">Total Patients</div>
          </div>
        </div>
      </div>

      {/* Appointment List */}
      <div className="section-card">
        <div className="section-card-header">
          <span className="section-card-title">Approved Appointments</span>
          {todayAppts.length > 0 && (
            <button className="btn btn-secondary btn-sm" onClick={() => navigate('/schedule')}>
              View All
            </button>
          )}
        </div>

        <div className="patient-list">
          {todayAppts.length === 0 ? (
            <div className="list-empty">
              <div className="list-empty-icon"><Calendar size={26} /></div>
              <span className="list-empty-text">No approved appointments yet.</span>
            </div>
          ) : (
            todayAppts.map(appt => (
              <div
                key={appt.id}
                className="patient-row"
                onClick={() => navigate(`/review/${appt.id}`)}
              >
                <div className="patient-row-avatar">
                  {appt.patientName?.charAt(0) || 'P'}
                </div>
                <div className="patient-row-info">
                  <div className="patient-row-name">{appt.patientName}</div>
                  <div className="patient-row-meta">
                    <Clock size={13} />
                    {appt.date} · {appt.time}
                  </div>
                </div>
                <div className="patient-row-actions">
                  <span className={`priority-badge ${appt.priority || 'normal'}`}>
                    {appt.priority || 'normal'}
                  </span>
                  <button className="btn btn-secondary btn-sm">
                    Review <ChevronRight size={14} />
                  </button>
                </div>
              </div>
            ))
          )}
        </div>
      </div>
    </div>
  );
};
