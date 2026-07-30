import React, { useEffect, useState } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { useHealth } from '../../contexts/HealthContext';
import { useNavigate } from 'react-router-dom';
import { firestoreService, Appointment } from '../../services/firestoreService';
import {
  Activity, Calendar, AlertTriangle,
  Users, MessageCircle, Clock, CheckCircle2
} from 'lucide-react';
import './Patient.css';

export const PatientDashboardScreen: React.FC = () => {
  const { currentUser }                          = useAuth();
  const { currentPatient, loadPatientData, isLoading } = useHealth();
  const navigate                                 = useNavigate();
  const [appointments, setAppointments]          = useState<Appointment[]>([]);

  useEffect(() => { loadPatientData(); }, []);

  useEffect(() => {
    if (!currentUser?.uid) return;
    const unsub = firestoreService.getPatientAppointments(currentUser.uid, appts =>
      setAppointments(appts)
    );
    return () => unsub();
  }, [currentUser]);

  if (isLoading) {
    return (
      <div className="loading-screen fade-in">
        <div className="spinner" style={{ width: 32, height: 32, borderWidth: 3 }} />
        <p>Loading your dashboard…</p>
      </div>
    );
  }

  const today      = new Date();
  const dateStr    = today.toLocaleDateString('en-US', { weekday: 'long', month: 'long', day: 'numeric' });
  const upcoming   = appointments.filter(a => a.status !== 'rejected');
  const nextAppt   = upcoming[0] ?? null;
  const priority   = currentPatient?.analysis?.priority ?? 'normal';

  const priorityBadge =
    priority === 'high' || priority === 'urgent'
      ? 'badge-danger'
      : priority === 'medium'
      ? 'badge-warning'
      : 'badge-success';

  return (
    <div className="fade-in">
      {/* ── Header ─────────────────── */}
      <div className="dash-header">
        <div className="dash-heading-group">
          <span className="dash-eyebrow">Care overview</span>
          <h1 className="dash-greeting">
            Good to see you, {currentUser?.name.split(' ')[0]}
          </h1>
          <p className="dash-subtitle">Your appointments, health status, and care options in one place.</p>
        </div>
        <div className="dash-date"><span>Today</span>{dateStr}</div>
      </div>

      {/* ── Stats pills ──────────────── */}
      <div className="dash-stats">
        <div className="stat-pill">
          <div className="stat-pill-icon teal"><Calendar size={22} /></div>
          <div className="stat-pill-body">
            <div className="stat-pill-value">{upcoming.length}</div>
            <div className="stat-pill-label">Appointments</div>
          </div>
        </div>
        <div className="stat-pill">
          <div className={`stat-pill-icon ${priority === 'high' || priority === 'urgent' ? 'red' : priority === 'medium' ? 'amber' : 'green'}`}>
            <Activity size={22} />
          </div>
          <div className="stat-pill-body">
            <div className="stat-pill-value" style={{ textTransform: 'capitalize' }}>
              {currentPatient ? priority : '—'}
            </div>
            <div className="stat-pill-label">Triage Priority</div>
          </div>
        </div>
        <div className="stat-pill">
          <div className="stat-pill-icon blue"><CheckCircle2 size={22} /></div>
          <div className="stat-pill-body">
            <div className="stat-pill-value">{currentPatient ? 'Active' : 'Pending'}</div>
            <div className="stat-pill-label">Profile Status</div>
          </div>
        </div>
      </div>

      {/* ── Onboarding banner (no profile yet) ── */}
      {!currentPatient && (
        <div className="onboarding-banner">
          <div className="onboarding-text">
            <h2 className="onboarding-title">Complete your health profile</h2>
            <p className="onboarding-desc">
              Run your first AI triage to get a personalised assessment, priority score, and specialist recommendation.
            </p>
          </div>
          <div className="onboarding-action">
            <button className="btn btn-primary btn-lg" onClick={() => navigate('/triage')}>
              Start Triage AI →
            </button>
          </div>
        </div>
      )}

      {/* ── Info cards ─────────────────── */}
      {currentPatient && (
        <div className="dash-grid">
          {/* Triage Card */}
          <div className="info-card">
            <div className="info-card-header">
              <span className="info-card-title">Latest Triage</span>
              <span className={`badge ${priorityBadge}`}>
                {priority.toUpperCase()}
              </span>
            </div>
            <div className="info-card-body">
              {currentPatient.symptoms && (
                <div className="info-row">
                  <span className="info-row-label">Symptoms</span>
                  <span className="info-row-value">{currentPatient.symptoms}</span>
                </div>
              )}
              {currentPatient.analysis?.meaning && (
                <div className="info-row">
                  <span className="info-row-label">Assessment</span>
                  <span className="info-row-value">{currentPatient.analysis.meaning}</span>
                </div>
              )}
              {currentPatient.analysis?.recommendation && (
                <div className="info-row">
                  <span className="info-row-label">Recommendation</span>
                  <span className="info-row-value">{currentPatient.analysis.recommendation}</span>
                </div>
              )}
              {currentPatient.analysis?.specialist && (
                <div className="info-row">
                  <span className="info-row-label">Referred Specialist</span>
                  <span className="info-row-value">{currentPatient.analysis.specialist}</span>
                </div>
              )}
              {!currentPatient.symptoms && !currentPatient.analysis && (
                <div className="empty-state">
                  <div className="empty-state-icon"><Activity size={26} /></div>
                  <span className="empty-state-title">No triage data yet</span>
                  <span className="empty-state-desc">Run a triage to get your health assessment.</span>
                  <button className="btn btn-primary btn-sm" onClick={() => navigate('/triage')}>
                    Start Triage AI
                  </button>
                </div>
              )}
              {(currentPatient.symptoms || currentPatient.analysis) && (
                <button
                  className="btn btn-secondary btn-sm"
                  style={{ marginTop: 'auto' }}
                  onClick={() => navigate('/doctors')}
                >
                  Find Specialists
                </button>
              )}
            </div>
          </div>

          {/* Appointments Card */}
          <div className="info-card">
            <div className="info-card-header">
              <span className="info-card-title">Appointments</span>
              <span className="badge badge-neutral">{upcoming.length} total</span>
            </div>
            <div className="info-card-body">
              {nextAppt ? (
                <>
                  <div className="appt-item">
                    <div className="appt-date-block">
                      <span className="appt-date-day">
                        {nextAppt.date?.split('/')[1] ?? '—'}
                      </span>
                      <span className="appt-date-mon">
                        {nextAppt.date
                          ? new Date(nextAppt.date).toLocaleDateString('en-US', { month: 'short' })
                          : ''}
                      </span>
                    </div>
                    <div className="appt-info">
                      <div className="appt-doctor">Dr. {nextAppt.doctorName}</div>
                      <div className="appt-meta">
                        <Clock size={13} />
                        {nextAppt.time}
                        &nbsp;·&nbsp;
                        <span>Token #{nextAppt.tokenId}</span>
                      </div>
                    </div>
                    <span className={`badge ${
                      nextAppt.status === 'approved' ? 'badge-success'
                      : nextAppt.status === 'rejected' ? 'badge-danger'
                      : 'badge-warning'
                    }`}>
                      {nextAppt.status}
                    </span>
                  </div>
                  {upcoming.length > 1 && (
                    <p style={{ fontSize: '0.8125rem', color: 'var(--text-muted)', textAlign: 'center' }}>
                      +{upcoming.length - 1} more appointment{upcoming.length - 1 > 1 ? 's' : ''}
                    </p>
                  )}
                </>
              ) : (
                <div className="empty-state">
                  <div className="empty-state-icon"><Calendar size={26} /></div>
                  <span className="empty-state-title">No appointments yet</span>
                  <span className="empty-state-desc">Book your first appointment with a specialist.</span>
                  <button className="btn btn-primary btn-sm" onClick={() => navigate('/doctors')}>
                    Book Appointment
                  </button>
                </div>
              )}
            </div>
          </div>
        </div>
      )}

      {/* ── Quick Actions ─────────────── */}
      <div className="dashboard-section-heading">
        <div><span className="dash-eyebrow">Get support</span><h2>Care actions</h2></div>
      </div>
      <div className="quick-actions">
        <div className="quick-action-card emergency" onClick={() => navigate('/triage')}>
          <div className="quick-action-icon red"><AlertTriangle size={24} /></div>
          <div>
            <div className="quick-action-title">Emergency SOS</div>
            <div className="quick-action-desc">Describe symptoms for immediate AI triage</div>
          </div>
        </div>

        <div className="quick-action-card" onClick={() => navigate('/ai-chat')}>
          <div className="quick-action-icon teal"><MessageCircle size={24} /></div>
          <div>
            <div className="quick-action-title">AI Health Chat</div>
            <div className="quick-action-desc">Ask health questions, get instant guidance</div>
          </div>
        </div>

        <div className="quick-action-card" onClick={() => navigate('/doctors')}>
          <div className="quick-action-icon blue"><Users size={24} /></div>
          <div>
            <div className="quick-action-title">Find Doctors</div>
            <div className="quick-action-desc">Browse verified specialists near you</div>
          </div>
        </div>
      </div>
    </div>
  );
};
