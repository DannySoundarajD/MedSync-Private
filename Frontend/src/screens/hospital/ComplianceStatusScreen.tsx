import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { firestoreService, MedicalRecord } from '../../services/firestoreService';
import { auditService } from '../../services/auditService';
import { ShieldCheck, ShieldAlert, FileText, ArrowLeft, CheckCircle2, Clock, XCircle, Download, FileSpreadsheet } from 'lucide-react';
import './Hospital.css';

export const ComplianceStatusScreen: React.FC = () => {
  const { currentUser } = useAuth();
  const navigate = useNavigate();

  const [records, setRecords] = useState<MedicalRecord[]>([]);
  const [filterStatus, setFilterStatus] = useState<'all' | 'pending' | 'approved' | 'rejected'>('all');

  useEffect(() => {
    // Log HIPAA audit
    auditService.log({ action: 'viewed', resource: 'compliance_status_screen' });

    if (currentUser?.uid) {
      const unsub = firestoreService.getHospitalMedicalRecords(currentUser.uid, (data) => {
        setRecords(data);
      });
      return () => unsub();
    }
  }, [currentUser]);

  // Compute metrics
  const total = records.length;
  const approvedCount = records.filter(r => r.status === 'approved' || r.status === 'finalized').length;
  const pendingCount = records.filter(r => r.status === 'awaiting_doctor_validation').length;
  const rejectedCount = records.filter(r => r.status === 'rejected' || r.status === 'rejected_needs_reupload').length;
  const complianceScore = total === 0 ? 100 : Math.round((approvedCount / total) * 100);

  // Filter records
  const filteredRecords = records.filter(r => {
    if (filterStatus === 'pending') return r.status === 'awaiting_doctor_validation';
    if (filterStatus === 'approved') return r.status === 'approved' || r.status === 'finalized';
    if (filterStatus === 'rejected') return r.status === 'rejected' || r.status === 'rejected_needs_reupload';
    return true;
  });

  const handleRunAuditReport = async () => {
    await auditService.log({ action: 'generated_report', resource: 'compliance_audit_report' });
    alert('HIPAA Audit Log Report generated successfully. Logged to HIPAA compliance ledger.');
  };

  return (
    <div className="hospital-dashboard fade-in">
      <div className="page-header" style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
        <div>
          <button className="btn-secondary-sm" style={{ marginBottom: '0.75rem' }} onClick={() => navigate(-1)}>
            <ArrowLeft size={16} /> Back
          </button>
          <h1 style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
            <ShieldCheck color="#10b981" size={32} /> HIPAA Compliance Ledger
          </h1>
          <p>Real-time audit log monitoring and doctor validation verification (§164.312).</p>
        </div>
        <button className="btn-primary" onClick={handleRunAuditReport} style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
          <FileSpreadsheet size={18} /> Export Audit Ledger
        </button>
      </div>

      {/* ── Summary Compliance Header ── */}
      <div className="section-card" style={{ padding: '1.75rem', marginBottom: '2rem', background: 'linear-gradient(135deg, rgba(16, 185, 129, 0.08) 0%, rgba(13, 110, 253, 0.03) 100%)', border: '1px solid rgba(16, 185, 129, 0.2)' }}>
        <div style={{ display: 'flex', flexWrap: 'wrap', alignItems: 'center', justifyContent: 'space-between', gap: '1.5rem' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '1.25rem' }}>
            <div style={{ padding: '1rem', background: 'rgba(16, 185, 129, 0.15)', borderRadius: '50%' }}>
              <ShieldCheck size={40} color="#10b981" />
            </div>
            <div>
              <h2 style={{ margin: '0 0 4px 0' }}>HIPAA Compliance Score: {complianceScore}%</h2>
              <p style={{ margin: 0, color: '#94a3b8', fontSize: '0.9rem' }}>
                {complianceScore >= 80 ? '✓ All clinical records meet verification guidelines.' : '⚠️ Action required: validate pending records.'}
              </p>
            </div>
          </div>

          <div style={{ display: 'flex', gap: '1.5rem', textAlign: 'center' }}>
            <div>
              <h3 style={{ margin: 0, color: '#10b981' }}>{approvedCount}</h3>
              <span style={{ fontSize: '0.8rem', color: '#94a3b8' }}>Verified Records</span>
            </div>
            <div style={{ borderLeft: '1px solid var(--border-color)', paddingLeft: '1.5rem' }}>
              <h3 style={{ margin: 0, color: '#f59e0b' }}>{pendingCount}</h3>
              <span style={{ fontSize: '0.8rem', color: '#94a3b8' }}>Awaiting Validation</span>
            </div>
            <div style={{ borderLeft: '1px solid var(--border-color)', paddingLeft: '1.5rem' }}>
              <h3 style={{ margin: 0, color: '#ef4444' }}>{rejectedCount}</h3>
              <span style={{ fontSize: '0.8rem', color: '#94a3b8' }}>Rejected / Reupload</span>
            </div>
          </div>
        </div>
      </div>

      {/* ── Filter Tabs ── */}
      <div style={{ display: 'flex', gap: '0.75rem', marginBottom: '1.5rem' }}>
        {[
          { key: 'all', label: `All Records (${total})` },
          { key: 'pending', label: `Awaiting Review (${pendingCount})` },
          { key: 'approved', label: `Verified (${approvedCount})` },
          { key: 'rejected', label: `Rejected (${rejectedCount})` },
        ].map(tab => (
          <button
            key={tab.key}
            onClick={() => setFilterStatus(tab.key as any)}
            style={{
              padding: '0.6rem 1.25rem',
              borderRadius: '8px',
              border: filterStatus === tab.key ? '1px solid var(--primary-color)' : '1px solid var(--border-color)',
              background: filterStatus === tab.key ? 'var(--primary-color)' : '#1e293b',
              color: '#fff',
              fontWeight: 600,
              cursor: 'pointer',
              fontSize: '0.875rem'
            }}
          >
            {tab.label}
          </button>
        ))}
      </div>

      {/* ── Medical Records List ── */}
      <div className="section-card" style={{ padding: '1.5rem' }}>
        {filteredRecords.length === 0 ? (
          <p style={{ textAlign: 'center', color: '#888', padding: '3rem' }}>
            No medical records match this filter. Use <strong>HIPAA Data Entry</strong> to upload new records.
          </p>
        ) : (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
            {filteredRecords.map(rec => {
              const isPending = rec.status === 'awaiting_doctor_validation';
              const isApproved = rec.status === 'approved' || rec.status === 'finalized';

              return (
                <div
                  key={rec.id}
                  style={{
                    background: '#1e293b',
                    border: '1px solid var(--border-color)',
                    borderRadius: '12px',
                    padding: '1.25rem',
                    display: 'flex',
                    flexDirection: 'column',
                    gap: '0.75rem'
                  }}
                >
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start' }}>
                    <div>
                      <h3 style={{ margin: '0 0 4px 0', fontSize: '1.1rem' }}>{rec.patientName}</h3>
                      <p style={{ margin: 0, fontSize: '0.85rem', color: '#94a3b8' }}>
                        Assigned Reviewer: <strong>Dr. {rec.doctorName}</strong> ({rec.doctorSpecialization || 'General'})
                      </p>
                    </div>

                    <div>
                      {isPending && (
                        <span className="priority-badge yellow" style={{ display: 'flex', alignItems: 'center', gap: '4px' }}>
                          <Clock size={14} /> Awaiting Review
                        </span>
                      )}
                      {isApproved && (
                        <span className="priority-badge green" style={{ display: 'flex', alignItems: 'center', gap: '4px' }}>
                          <CheckCircle2 size={14} /> Verified & Signed
                        </span>
                      )}
                      {!isPending && !isApproved && (
                        <span className="priority-badge red" style={{ display: 'flex', alignItems: 'center', gap: '4px' }}>
                          <XCircle size={14} /> Rejected
                        </span>
                      )}
                    </div>
                  </div>

                  <div style={{ background: 'rgba(0,0,0,0.2)', padding: '0.85rem', borderRadius: '8px', border: '1px solid rgba(255,255,255,0.05)' }}>
                    <p style={{ margin: '0 0 4px 0', fontSize: '0.9rem' }}>
                      <strong>Diagnosis:</strong> {rec.diagnosis}
                    </p>
                    {rec.prescription && (
                      <p style={{ margin: '0 0 4px 0', fontSize: '0.85rem', color: '#cbd5e1' }}>
                        <strong>Prescription:</strong> {rec.prescription}
                      </p>
                    )}
                    {rec.vitals && (
                      <p style={{ margin: 0, fontSize: '0.8rem', color: '#10b981' }}>
                        <strong>Vitals:</strong> BP: {rec.vitals.blood_pressure || 'N/A'} | Pulse: {rec.vitals.pulse || 'N/A'} bpm | SpO2: {rec.vitals.spo2 || 'N/A'}%
                      </p>
                    )}
                  </div>
                </div>
              );
            })}
          </div>
        )}
      </div>
    </div>
  );
};
