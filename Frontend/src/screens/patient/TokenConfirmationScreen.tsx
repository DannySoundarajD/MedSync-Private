import React, { useEffect, useState } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import { firestoreService, Appointment } from '../../services/firestoreService';
import { CheckCircle, Download, Home, Calendar, Clock, User, Building2 } from 'lucide-react';
import { pdfService } from '../../services/pdfService';
import './Patient.css';

export const TokenConfirmationScreen: React.FC = () => {
  const { tokenId }  = useParams<{ tokenId: string }>();
  const navigate     = useNavigate();
  const [appointment, setAppointment] = useState<Appointment | null>(null);

  useEffect(() => {
    const stored = sessionStorage.getItem('lastAppointmentId');
    if (stored) firestoreService.getAppointment(stored).then(setAppointment);
  }, [tokenId]);

  const handleDownload = async () => {
    if (!appointment) { window.print(); return; }
    await pdfService.generatePrescriptionPdf({
      id: appointment.id,
      time: new Date().toISOString(),
      hospitalName: appointment.hospitalName,
      doctorName: appointment.doctorName,
      patientId: appointment.patientId,
      patientName: appointment.patientName,
      patientAge: appointment.patientAge,
      patientHistory: appointment.patientHistory,
      patientSymptoms: appointment.patientSymptoms,
      ai_remedy: appointment.ai_remedy || 'To be determined',
      ai_medicine: appointment.ai_medicine || 'To be determined',
      doctor_opinion: 'Pending doctor review',
    });
  };

  return (
    <div className="confirm-page fade-in">
      {/* Success icon */}
      <div className="confirm-success-icon">
        <CheckCircle size={40} />
      </div>

      <h1 className="confirm-title">Booking Confirmed!</h1>
      <p className="confirm-desc">
        Your appointment is scheduled and pending doctor approval. Show your token at the reception desk.
      </p>

      {/* Token */}
      <div className="token-display">
        <div className="token-display-label">Appointment Token</div>
        <div className="token-display-value">{tokenId}</div>
        <div className="token-display-hint">Present this token at the reception desk</div>
      </div>

      {/* Appointment details */}
      {appointment && (
        <div className="confirm-details-card">
          <div className="confirm-detail-row">
            <User size={16} />
            <div>
              <div className="confirm-detail-label">Doctor</div>
              <div className="confirm-detail-value">Dr. {appointment.doctorName}</div>
            </div>
          </div>
          <div className="confirm-detail-row">
            <Building2 size={16} />
            <div>
              <div className="confirm-detail-label">Hospital</div>
              <div className="confirm-detail-value">{appointment.hospitalName || 'MedSync Network'}</div>
            </div>
          </div>
          <div className="confirm-detail-row">
            <Calendar size={16} />
            <div>
              <div className="confirm-detail-label">Date</div>
              <div className="confirm-detail-value">{appointment.date}</div>
            </div>
          </div>
          <div className="confirm-detail-row">
            <Clock size={16} />
            <div>
              <div className="confirm-detail-label">Time</div>
              <div className="confirm-detail-value">{appointment.time}</div>
            </div>
          </div>
        </div>
      )}

      {/* Actions */}
      <div className="confirm-actions">
        <button className="btn btn-secondary" onClick={handleDownload}>
          <Download size={16} /> Download Ticket
        </button>
        <button className="btn btn-primary" onClick={() => navigate('/dashboard')}>
          <Home size={16} /> Back to Dashboard
        </button>
      </div>
    </div>
  );
};
