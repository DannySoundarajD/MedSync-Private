import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { authService } from '../../services/authService';
import { firestoreService } from '../../services/firestoreService';
import { auditService } from '../../services/auditService';
import { MedSyncUser } from '../../models/UserModel';
import { ShieldCheck, User, Activity, FileText, CheckCircle, ArrowLeft, Loader } from 'lucide-react';
import './Hospital.css';

export const HIPAADataEntryScreen: React.FC = () => {
  const { currentUser } = useAuth();
  const navigate = useNavigate();

  const [patients, setPatients] = useState<MedSyncUser[]>([]);
  const [doctors, setDoctors] = useState<MedSyncUser[]>([]);
  const [loadingUsers, setLoadingUsers] = useState(true);

  // Form States
  const [selectedPatientId, setSelectedPatientId] = useState('');
  const [selectedDoctorId, setSelectedDoctorId] = useState('');
  const [diagnosis, setDiagnosis] = useState('');
  const [testResults, setTestResults] = useState('');
  const [prescription, setPrescription] = useState('');
  const [notes, setNotes] = useState('');

  // Vitals
  const [bp, setBp] = useState('');
  const [pulse, setPulse] = useState('');
  const [temp, setTemp] = useState('');
  const [spo2, setSpo2] = useState('');

  const [isSubmitting, setIsSubmitting] = useState(false);
  const [successMsg, setSuccessMsg] = useState('');
  const [errorMsg, setErrorMsg] = useState('');

  useEffect(() => {
    // Log HIPAA Audit event on page view
    auditService.log({ action: 'opened_form', resource: 'hipaa_data_entry' });

    const loadData = async () => {
      try {
        const [allDocs, allPats] = await Promise.all([
          authService.getAllDoctors(),
          authService.getAllPatients(),
        ]);
        setDoctors(allDocs);
        setPatients(allPats);
      } catch (err) {
        console.error(err);
      } finally {
        setLoadingUsers(false);
      }
    };
    loadData();
  }, []);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!selectedPatientId || !selectedDoctorId || !diagnosis.trim() || !currentUser?.uid) {
      setErrorMsg('Please select a patient, a reviewing doctor, and enter a diagnosis.');
      return;
    }

    setIsSubmitting(true);
    setErrorMsg('');
    setSuccessMsg('');

    try {
      const patientObj = patients.find(p => p.uid === selectedPatientId);
      const doctorObj = doctors.find(d => d.uid === selectedDoctorId);

      const recordId = await firestoreService.createMedicalRecord({
        hospitalId: currentUser.uid,
        patientId: selectedPatientId,
        patientName: patientObj?.name || 'Patient ' + selectedPatientId.substring(0, 5),
        patientAccountId: patientObj?.accountId || selectedPatientId,
        doctorId: selectedDoctorId,
        doctorName: doctorObj?.name || 'Dr. Reviewer',
        doctorSpecialization: doctorObj?.specialization || 'General Physician',
        diagnosis: diagnosis.trim(),
        testResults: testResults.trim(),
        prescription: prescription.trim(),
        notes: notes.trim(),
        vitals: {
          blood_pressure: bp.trim(),
          pulse: pulse.trim(),
          temperature: temp.trim(),
          spo2: spo2.trim()
        },
        status: 'awaiting_doctor_validation'
      });

      // Audit Log for HIPAA Compliance
      await auditService.log({
        action: 'created_medical_record',
        resource: 'medical_records',
        resourceId: recordId,
        patientId: selectedPatientId
      });

      setSuccessMsg('Record submitted successfully! Awaiting doctor validation.');
      // Reset form fields
      setDiagnosis('');
      setTestResults('');
      setPrescription('');
      setNotes('');
      setBp('');
      setPulse('');
      setTemp('');
      setSpo2('');
      setSelectedPatientId('');
      setSelectedDoctorId('');

      setTimeout(() => setSuccessMsg(''), 4000);
    } catch (err: any) {
      setErrorMsg(err.message || 'Failed to submit record');
    } finally {
      setIsSubmitting(false);
    }
  };

  return (
    <div className="hospital-dashboard fade-in" style={{ maxWidth: '1000px', margin: '0 auto' }}>
      <div className="page-header" style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
        <div>
          <button className="btn-secondary-sm" style={{ marginBottom: '0.75rem' }} onClick={() => navigate(-1)}>
            <ArrowLeft size={16} /> Back
          </button>
          <h1 style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
            <ShieldCheck color="#ef4444" size={32} /> HIPAA Data Entry
          </h1>
          <p>Secure upload of clinical notes, vitals, and diagnostic records.</p>
        </div>
        <div style={{ background: 'rgba(239, 68, 68, 0.1)', border: '1px solid rgba(239, 68, 68, 0.3)', padding: '0.75rem 1.25rem', borderRadius: '10px', fontSize: '0.85rem', color: '#ff6b6b', fontWeight: 600 }}>
          🔒 §164.312 HIPAA Compliant
        </div>
      </div>

      {successMsg && (
        <div style={{ background: 'rgba(16, 185, 129, 0.15)', border: '1px solid #10b981', color: '#10b981', padding: '1rem', borderRadius: '10px', marginBottom: '1.5rem', display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
          <CheckCircle size={20} /> {successMsg}
        </div>
      )}

      {errorMsg && (
        <div style={{ background: 'rgba(239, 68, 68, 0.15)', border: '1px solid #ef4444', color: '#ff4d4d', padding: '1rem', borderRadius: '10px', marginBottom: '1.5rem' }}>
          {errorMsg}
        </div>
      )}

      <form onSubmit={handleSubmit} className="section-card" style={{ padding: '2rem' }}>
        {/* Patient & Doctor Assignment */}
        <h3 style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', marginTop: 0, borderBottom: '1px solid var(--border-color)', paddingBottom: '0.75rem' }}>
          <User size={20} color="var(--primary-color)" /> Patient & Doctor Assignment
        </h3>

        <div className="grid-2-col" style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '1.5rem', marginBottom: '1.5rem' }}>
          <div className="form-group">
            <label style={{ fontWeight: 600, display: 'block', marginBottom: '0.5rem' }}>Select Patient *</label>
            <select
              value={selectedPatientId}
              onChange={e => setSelectedPatientId(e.target.value)}
              style={{ width: '100%', padding: '0.75rem', borderRadius: '8px', border: '1px solid var(--border-color)', background: '#1e293b', color: '#fff' }}
              required
            >
              <option value="">-- Select Patient --</option>
              {patients.map(p => (
                <option key={p.uid} value={p.uid}>
                  {p.name} ({p.email || p.uid.substring(0, 6)})
                </option>
              ))}
            </select>
          </div>

          <div className="form-group">
            <label style={{ fontWeight: 600, display: 'block', marginBottom: '0.5rem' }}>Reviewing Doctor *</label>
            <select
              value={selectedDoctorId}
              onChange={e => setSelectedDoctorId(e.target.value)}
              style={{ width: '100%', padding: '0.75rem', borderRadius: '8px', border: '1px solid var(--border-color)', background: '#1e293b', color: '#fff' }}
              required
            >
              <option value="">-- Select Reviewing Doctor --</option>
              {doctors.map(d => (
                <option key={d.uid} value={d.uid}>
                  Dr. {d.name} ({d.specialization || 'General'})
                </option>
              ))}
            </select>
          </div>
        </div>

        {/* Clinical Information */}
        <h3 style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', borderBottom: '1px solid var(--border-color)', paddingBottom: '0.75rem', marginTop: '1.5rem' }}>
          <FileText size={20} color="#3b82f6" /> Clinical Findings
        </h3>

        <div className="form-group" style={{ marginBottom: '1.25rem' }}>
          <label style={{ fontWeight: 600, display: 'block', marginBottom: '0.5rem' }}>Diagnosis *</label>
          <input
            type="text"
            placeholder="Primary diagnosis (e.g., Acute Bronchitis, Hypertension Stage 1)"
            value={diagnosis}
            onChange={e => setDiagnosis(e.target.value)}
            style={{ width: '100%', padding: '0.75rem', borderRadius: '8px', border: '1px solid var(--border-color)', background: '#1e293b', color: '#fff' }}
            required
          />
        </div>

        <div className="grid-2-col" style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '1.5rem', marginBottom: '1.25rem' }}>
          <div className="form-group">
            <label style={{ fontWeight: 600, display: 'block', marginBottom: '0.5rem' }}>Test Results</label>
            <textarea
              rows={3}
              placeholder="Lab / Imaging results details..."
              value={testResults}
              onChange={e => setTestResults(e.target.value)}
              style={{ width: '100%', padding: '0.75rem', borderRadius: '8px', border: '1px solid var(--border-color)', background: '#1e293b', color: '#fff' }}
            />
          </div>

          <div className="form-group">
            <label style={{ fontWeight: 600, display: 'block', marginBottom: '0.5rem' }}>Prescription Details</label>
            <textarea
              rows={3}
              placeholder="Rx Medication list, dosage, and frequency..."
              value={prescription}
              onChange={e => setPrescription(e.target.value)}
              style={{ width: '100%', padding: '0.75rem', borderRadius: '8px', border: '1px solid var(--border-color)', background: '#1e293b', color: '#fff' }}
            />
          </div>
        </div>

        <div className="form-group" style={{ marginBottom: '1.5rem' }}>
          <label style={{ fontWeight: 600, display: 'block', marginBottom: '0.5rem' }}>Clinical Notes</label>
          <textarea
            rows={2}
            placeholder="Additional observations or progress notes..."
            value={notes}
            onChange={e => setNotes(e.target.value)}
            style={{ width: '100%', padding: '0.75rem', borderRadius: '8px', border: '1px solid var(--border-color)', background: '#1e293b', color: '#fff' }}
          />
        </div>

        {/* Patient Vitals */}
        <h3 style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', borderBottom: '1px solid var(--border-color)', paddingBottom: '0.75rem', marginTop: '1.5rem' }}>
          <Activity size={20} color="#10b981" /> Patient Vitals
        </h3>

        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(180px, 1fr))', gap: '1rem', marginBottom: '2rem' }}>
          <div className="form-group">
            <label style={{ fontSize: '0.85rem', color: '#94a3b8' }}>Blood Pressure</label>
            <input
              type="text"
              placeholder="e.g. 120/80"
              value={bp}
              onChange={e => setBp(e.target.value)}
              style={{ width: '100%', padding: '0.6rem', borderRadius: '8px', border: '1px solid var(--border-color)', background: '#1e293b', color: '#fff' }}
            />
          </div>

          <div className="form-group">
            <label style={{ fontSize: '0.85rem', color: '#94a3b8' }}>Pulse (bpm)</label>
            <input
              type="text"
              placeholder="e.g. 72"
              value={pulse}
              onChange={e => setPulse(e.target.value)}
              style={{ width: '100%', padding: '0.6rem', borderRadius: '8px', border: '1px solid var(--border-color)', background: '#1e293b', color: '#fff' }}
            />
          </div>

          <div className="form-group">
            <label style={{ fontSize: '0.85rem', color: '#94a3b8' }}>Temperature (°F)</label>
            <input
              type="text"
              placeholder="e.g. 98.6"
              value={temp}
              onChange={e => setTemp(e.target.value)}
              style={{ width: '100%', padding: '0.6rem', borderRadius: '8px', border: '1px solid var(--border-color)', background: '#1e293b', color: '#fff' }}
            />
          </div>

          <div className="form-group">
            <label style={{ fontSize: '0.85rem', color: '#94a3b8' }}>SpO2 (%)</label>
            <input
              type="text"
              placeholder="e.g. 98"
              value={spo2}
              onChange={e => setSpo2(e.target.value)}
              style={{ width: '100%', padding: '0.6rem', borderRadius: '8px', border: '1px solid var(--border-color)', background: '#1e293b', color: '#fff' }}
            />
          </div>
        </div>

        <button
          type="submit"
          disabled={isSubmitting}
          className="btn-primary"
          style={{ width: '100%', padding: '1rem', fontSize: '1rem', display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '0.5rem' }}
        >
          {isSubmitting ? <><Loader size={20} className="spin" /> Uploading Record...</> : <><CheckCircle size={20} /> Submit & Send for Doctor Validation</>}
        </button>
      </form>
    </div>
  );
};
