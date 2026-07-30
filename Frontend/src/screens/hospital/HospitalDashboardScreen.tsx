import React, { useEffect, useState } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { useNavigate } from 'react-router-dom';
import { firestoreService, HospitalSlot, MedicalRecord } from '../../services/firestoreService';
import { auditService } from '../../services/auditService';
import {
  Calendar, ShieldCheck, FilePlus, Activity,
  Clock, AlertTriangle, Users, Building2, ChevronRight
} from 'lucide-react';
import './Hospital.css';

export const HospitalDashboardScreen: React.FC = () => {
  const { currentUser } = useAuth();
  const navigate        = useNavigate();
  const [slots,     setSlots]     = useState<HospitalSlot[]>([]);
  const [records,   setRecords]   = useState<MedicalRecord[]>([]);
  const [resources, setResources] = useState<Record<string, number>>({});

  useEffect(() => {
    if (!currentUser?.uid) return;
    auditService.log({ action: 'viewed', resource: 'hospital_dashboard' });

    const unsubSlots   = firestoreService.getHospitalSlots(currentUser.uid, setSlots);
    const unsubRecords = firestoreService.getHospitalMedicalRecords(currentUser.uid, setRecords);
    firestoreService.getHospitalResources(currentUser.uid).then(setResources);

    return () => { unsubSlots(); unsubRecords(); };
  }, [currentUser]);

  const totalBooked     = slots.reduce((a, s) => a + (s.bookedCount || 0), 0);
  const totalSlots      = slots.length;
  const pendingRecords  = records.filter(r => r.status === 'awaiting_doctor_validation').length;
  const approvedRecords = records.filter(r => r.status === 'approved' || r.status === 'finalized').length;
  const complianceScore = records.length === 0
    ? 100
    : Math.round((approvedRecords / records.length) * 100);

  const today = new Date().toLocaleDateString('en-US', {
    weekday: 'long', month: 'long', day: 'numeric'
  });

  return (
    <div className="hospital-page fade-in">
      {/* Header */}
      <div style={{ display:'flex', alignItems:'flex-start', justifyContent:'space-between', marginBottom:'var(--s8)', gap:'var(--s4)' }}>
        <div>
          <h1 style={{ fontFamily:'var(--font-display)', fontSize:'1.625rem', fontWeight:800, letterSpacing:'-.03em', marginBottom:'var(--s1)' }}>
            {currentUser?.name || 'Hospital'} Portal
          </h1>
          <p style={{ color:'var(--text-secondary)', fontSize:'0.9375rem' }}>
            Real-time capacity, slot management, and HIPAA compliance
          </p>
        </div>
        <span style={{ fontSize:'0.875rem', color:'var(--text-muted)', whiteSpace:'nowrap' }}>{today}</span>
      </div>

      {/* KPI Strip */}
      <div className="kpi-strip">
        <div className="kpi-card">
          <div className="kpi-icon teal"><Calendar size={24} /></div>
          <div className="kpi-body">
            <div className="kpi-value">{totalBooked}</div>
            <div className="kpi-label">Booked Today</div>
          </div>
        </div>
        <div className="kpi-card">
          <div className="kpi-icon blue"><Clock size={24} /></div>
          <div className="kpi-body">
            <div className="kpi-value">{totalSlots}</div>
            <div className="kpi-label">Active Slots</div>
          </div>
        </div>
        <div className="kpi-card">
          <div className="kpi-icon amber"><AlertTriangle size={24} /></div>
          <div className="kpi-body">
            <div className="kpi-value">{pendingRecords}</div>
            <div className="kpi-label">Records Pending</div>
          </div>
        </div>
        <div className="kpi-card">
          <div className={`kpi-icon ${complianceScore >= 80 ? 'green' : 'red'}`}>
            <ShieldCheck size={24} />
          </div>
          <div className="kpi-body">
            <div className="kpi-value">{complianceScore}%</div>
            <div className="kpi-label">HIPAA Score</div>
          </div>
        </div>
      </div>

      {/* Resource Row */}
      <div className="resource-row">
        <div className="resource-card">
          <div className="resource-icon blue"><Building2 size={24} /></div>
          <div className="resource-info">
            <div className="resource-label">General Beds</div>
            <div className="resource-value">{resources.generalBeds ?? 50} Available</div>
          </div>
        </div>
        <div className="resource-card">
          <div className="resource-icon red"><Activity size={24} /></div>
          <div className="resource-info">
            <div className="resource-label">ICU Units</div>
            <div className="resource-value">{resources.icuBeds ?? 10} Available</div>
          </div>
        </div>
        <div className="resource-card">
          <div className="resource-icon green"><Users size={24} /></div>
          <div className="resource-info">
            <div className="resource-label">Doctors On Call</div>
            <div className="resource-value">{resources.doctorsOnCall ?? 8} Staffed</div>
          </div>
        </div>
      </div>

      {/* Alert Banner */}
      {pendingRecords > 0 && (
        <div className="alert-banner warning" onClick={() => navigate('/compliance')}>
          <div className="alert-banner-left">
            <AlertTriangle size={22} />
            <div>
              <div className="alert-banner-title">
                {pendingRecords} Records Awaiting Doctor Validation
              </div>
              <div className="alert-banner-desc">
                Clinical uploads require physician review to finalise HIPAA compliance.
              </div>
            </div>
          </div>
          <button className="btn btn-sm" style={{ background:'var(--warning)', color:'white', border:'none', fontWeight:600, flexShrink:0 }}>
            Review Queue <ChevronRight size={14} />
          </button>
        </div>
      )}

      {/* Operations Grid */}
      <div className="ops-grid">
        <div className="ops-card" onClick={() => navigate('/slots')}>
          <div className="ops-card-icon teal"><Calendar size={26} /></div>
          <div>
            <div className="ops-card-title">Slot Management</div>
            <div className="ops-card-desc">Schedule & token capacity</div>
          </div>
        </div>
        <div className="ops-card" onClick={() => navigate('/hipaa-entry')}>
          <div className="ops-card-icon red"><FilePlus size={26} /></div>
          <div>
            <div className="ops-card-title">HIPAA Data Entry</div>
            <div className="ops-card-desc">Secure clinical upload</div>
          </div>
        </div>
        <div className="ops-card" onClick={() => navigate('/resources')}>
          <div className="ops-card-icon green"><Activity size={26} /></div>
          <div>
            <div className="ops-card-title">Resource Usage</div>
            <div className="ops-card-desc">Monitor beds & oxygen</div>
          </div>
        </div>
        <div className="ops-card" onClick={() => navigate('/compliance')}>
          <div className="ops-card-icon purple"><ShieldCheck size={26} /></div>
          <div>
            <div className="ops-card-title">Compliance & Audit</div>
            <div className="ops-card-desc">HIPAA verification queue</div>
          </div>
        </div>
      </div>

      {/* Slot Allocations */}
      <div className="section-card">
        <div className="section-card-header">
          <span className="section-card-title">Recent Slot Allocations</span>
          <button className="btn btn-secondary btn-sm" onClick={() => navigate('/slots')}>
            Manage All
          </button>
        </div>
        <div className="activity-list">
          {slots.length === 0 ? (
            <div className="list-empty">
              <Calendar size={28} />
              <span>No slot allocations yet. Click Slot Management to add.</span>
            </div>
          ) : (
            slots.slice(0, 6).map(slot => (
              <div key={slot.id} className="activity-row">
                <div className="activity-row-info">
                  <div className="activity-row-title">
                    Dr. {slot.doctorName}
                    {slot.specialization ? ` · ${slot.specialization}` : ''}
                  </div>
                  <div className="activity-row-meta">
                    {slot.date} · {slot.startTime} – {slot.endTime}
                  </div>
                </div>
                <span className="capacity-badge">
                  {slot.bookedCount} / {slot.capacity} booked
                </span>
              </div>
            ))
          )}
        </div>
      </div>
    </div>
  );
};
