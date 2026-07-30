import React, { useState, useEffect } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { firestoreService, Appointment } from '../../services/firestoreService';
import { aiService } from '../../services/aiService';
import { pdfService } from '../../services/pdfService';
import { Activity, ClipboardList, Download, Loader } from 'lucide-react';
import './Doctor.css';

export const DoctorMedicalReviewScreen: React.FC = () => {
  const { appointmentId } = useParams<{ appointmentId: string }>();
  const { currentUser } = useAuth();
  const navigate = useNavigate();

  const [appointment, setAppointment] = useState<Appointment | null>(null);
  const [loading, setLoading] = useState(true);
  const [prescription, setPrescription] = useState('');
  const [notes, setNotes] = useState('');
  const [aiRemedy, setAiRemedy] = useState('');
  const [aiMedicine, setAiMedicine] = useState('');
  const [aiLoading, setAiLoading] = useState(false);
  const [isGenerating, setIsGenerating] = useState(false);

  useEffect(() => {
    if (!appointmentId) return;
    firestoreService.getAppointment(appointmentId).then((appt) => {
      setAppointment(appt);
      setLoading(false);

      // Auto-fetch AI consultation suggestion if not already present
      if (appt && !appt.ai_remedy) {
        setAiLoading(true);
        aiService.getConsultationSuggestion(
          appt.patientSymptoms,
          appt.patientHistory,
          appt.patientAge
        ).then(result => {
          setAiRemedy(result.remedy);
          setAiMedicine(result.medicine);
          setAiLoading(false);
        });
      } else if (appt?.ai_remedy) {
        setAiRemedy(appt.ai_remedy);
        setAiMedicine(appt.ai_medicine || '');
      }
    });
  }, [appointmentId]);

  const handleComplete = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!appointment || !appointmentId) return;
    setIsGenerating(true);

    try {
      // Save to Firestore
      await firestoreService.completeReview(appointmentId, notes + '\n\nRx: ' + prescription, aiRemedy, aiMedicine);

      // Generate PDF
      await pdfService.generatePrescriptionPdf({
        id: appointmentId,
        time: new Date().toISOString(),
        hospitalName: appointment.hospitalName || currentUser?.affiliatedHospitals?.[0] || 'MedSync Network',
        doctorName: currentUser?.name,
        patientId: appointment.patientId,
        patientName: appointment.patientName,
        patientAge: appointment.patientAge,
        patientHistory: appointment.patientHistory,
        patientSymptoms: appointment.patientSymptoms,
        ai_remedy: aiRemedy,
        ai_medicine: aiMedicine,
        doctor_opinion: notes + '\n\nRx: ' + prescription
      });

      navigate('/dashboard');
    } catch (err) {
      console.error(err);
    } finally {
      setIsGenerating(false);
    }
  };

  if (loading) return <div className="screen-placeholder">Loading patient data...</div>;
  if (!appointment) return <div className="screen-placeholder">Appointment not found.</div>;

  return (
    <div className="doctor-dashboard fade-in">
      <div className="page-header">
        <button className="btn-secondary-sm" style={{ marginBottom: '1rem' }} onClick={() => navigate(-1)}>
          &larr; Back
        </button>
        <h1>Medical Review</h1>
        <p>{appointment.patientName}</p>
      </div>

      <div className="stats-grid">
        <div className="section-card" style={{ padding: '1.5rem', flex: 1 }}>
          <h3 style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', marginTop: 0 }}>
            <Activity size={20} color="#ff4d4d" /> Patient Vitals & Triage
          </h3>
          <p><strong>Reported Symptoms:</strong> {appointment.patientSymptoms}</p>
          <p><strong>AI Triage Priority:</strong> <span className={`priority-badge ${appointment.priority}`}>{appointment.priority?.toUpperCase()}</span></p>
          <p><strong>Previous Conditions:</strong> {appointment.patientHistory || 'None'}</p>
          <p><strong>Appointment:</strong> {appointment.date} at {appointment.time}</p>
        </div>

        <div className="section-card" style={{ padding: '1.5rem', flex: 1 }}>
          <h3 style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', marginTop: 0 }}>
            {aiLoading ? <Loader size={20} className="spin" /> : <Activity size={20} color="#0d6efd" />} AI Consultation
          </h3>
          {aiLoading ? (
            <p style={{ color: '#888' }}>AI is generating suggestions...</p>
          ) : (
            <>
              <p><strong>Remedy:</strong> {aiRemedy || 'N/A'}</p>
              <p><strong>Medicine:</strong> {aiMedicine || 'N/A'}</p>
            </>
          )}
        </div>
      </div>

      <div className="section-card" style={{ padding: '1.5rem' }}>
        <h3 style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', marginTop: 0, marginBottom: '1.5rem' }}>
          <ClipboardList size={20} color="var(--primary-color)" /> Diagnosis & Prescription
        </h3>
        <form onSubmit={handleComplete}>
          <div className="form-group mb-4">
            <label>Clinical Notes</label>
            <textarea
              rows={4}
              value={notes}
              onChange={e => setNotes(e.target.value)}
              placeholder="Enter your observations..."
              style={{ width: '100%', padding: '0.75rem', borderRadius: '8px', border: '1px solid var(--border-color)', backgroundColor: 'transparent', color: 'white' }}
            ></textarea>
          </div>

          <div className="form-group mb-4">
            <label>Prescription</label>
            <textarea
              rows={3}
              value={prescription}
              onChange={e => setPrescription(e.target.value)}
              placeholder="Rx Details..."
              style={{ width: '100%', padding: '0.75rem', borderRadius: '8px', border: '1px solid var(--border-color)', backgroundColor: 'transparent', color: 'white' }}
            ></textarea>
          </div>

          <button type="submit" disabled={isGenerating} className="btn-primary" style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
            {isGenerating ? 'Saving & Generating PDF...' : <><Download size={18} /> Complete Review & Download PDF</>}
          </button>
        </form>
      </div>
    </div>
  );
};
