import React, { useState, useEffect } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { useHealth } from '../../contexts/HealthContext';
import { authService } from '../../services/authService';
import { firestoreService } from '../../services/firestoreService';
import { aiService } from '../../services/aiService';
import { auditService } from '../../services/auditService';
import { MedSyncUser } from '../../models/UserModel';
import { Calendar, Clock, CheckCircle, Activity, Loader } from 'lucide-react';
import './Patient.css';

export const SlotBookingScreen: React.FC = () => {
  const { doctorId }   = useParams<{ doctorId: string }>();
  const { currentUser }    = useAuth();
  const { currentPatient } = useHealth();
  const navigate           = useNavigate();

  const [doctor, setDoctor]               = useState<MedSyncUser | null>(null);
  const [selectedDate, setSelectedDate]   = useState('');
  const [selectedTime, setSelectedTime]   = useState('');
  const [availableSlots, setAvailableSlots] = useState<string[]>([]);
  const [loadingSlots, setLoadingSlots]   = useState(false);
  const [isBooking, setIsBooking]         = useState(false);

  useEffect(() => {
    if (doctorId) authService.getUserData(doctorId).then(setDoctor);
  }, [doctorId]);

  useEffect(() => {
    if (!doctorId || !selectedDate) return;
    setLoadingSlots(true);
    setSelectedTime('');
    firestoreService.getAvailableSlots(doctorId, selectedDate).then(slots => {
      setAvailableSlots(slots);
      setLoadingSlots(false);
    });
  }, [doctorId, selectedDate]);

  const handleBook = async () => {
    if (!selectedDate || !selectedTime || !currentUser || !doctorId || !doctor) return;
    setIsBooking(true);
    try {
      const priority = currentPatient?.analysis?.priority || 'green';
      const symptoms = currentPatient?.symptoms || 'General consultation';
      const history  = currentPatient?.history  || '';
      const age      = currentUser.dob
        ? new Date().getFullYear() - parseInt(currentUser.dob.split('-')[0])
        : 30;

      const suggestion  = await aiService.getConsultationSuggestion(symptoms, history, age);
      const tokenId     = `T-${Date.now().toString().slice(-6)}`;
      const appointmentId = await firestoreService.createAppointment({
        patientId: currentUser.uid,
        patientName: currentUser.name,
        patientSymptoms: symptoms,
        patientHistory: history,
        patientAge: age,
        doctorId,
        doctorName: doctor.name,
        hospitalName: doctor.affiliatedHospitals?.[0] || 'MedSync Network',
        date: selectedDate,
        time: selectedTime,
        status: 'pending',
        priority,
        ai_remedy: suggestion.remedy,
        ai_medicine: suggestion.medicine,
        tokenId,
      });

      sessionStorage.setItem('lastAppointmentId', appointmentId);
      await auditService.log({ action: 'created', resource: 'appointment', patientId: currentUser.uid });
      navigate(`/confirmation/${tokenId}`);
    } catch (err) {
      console.error('Booking failed:', err);
    } finally {
      setIsBooking(false);
    }
  };

  return (
    <div className="booking-page fade-in">
      {/* Header */}
      <div className="booking-page-header">
        <h1 className="booking-page-title">Book Appointment</h1>
        {doctor && (
          <p className="booking-page-sub">
            with <strong>Dr. {doctor.name}</strong>
            {doctor.specialization ? ` · ${doctor.specialization}` : ''}
          </p>
        )}
      </div>

      <div className="booking-card">
        {/* Date picker */}
        <div className="booking-section">
          <div className="booking-section-label">
            <Calendar size={16} /> Select Date
          </div>
          <input
            type="date"
            className="form-input"
            value={selectedDate}
            onChange={e => setSelectedDate(e.target.value)}
            min={new Date().toISOString().split('T')[0]}
          />
        </div>

        {/* Time slots */}
        {selectedDate && (
          <div className="booking-section">
            <div className="booking-section-label">
              <Clock size={16} />
              Available Time Slots
              {loadingSlots && <Loader size={14} className="spinner" style={{ marginLeft: 8 }} />}
            </div>

            {!loadingSlots && availableSlots.length === 0 ? (
              <div className="no-slots-msg">
                No available slots on this date. Please choose another date.
              </div>
            ) : (
              <div className="time-slots">
                {availableSlots.map(time => (
                  <div
                    key={time}
                    className={`time-slot ${selectedTime === time ? 'selected' : ''}`}
                    onClick={() => setSelectedTime(time)}
                  >
                    {time}
                  </div>
                ))}
              </div>
            )}
          </div>
        )}

        {/* Triage summary */}
        {currentPatient?.analysis && (
          <div className="booking-section">
            <div className="triage-summary-box">
              <Activity size={16} />
              <span>
                <strong>AI Triage:</strong> {currentPatient.analysis.meaning}
                {' '}({currentPatient.analysis.priority?.toUpperCase()})
              </span>
            </div>
          </div>
        )}

        {/* Confirm button */}
        <div className="booking-section">
          <button
            className="btn btn-primary btn-full btn-lg"
            disabled={!selectedDate || !selectedTime || isBooking}
            onClick={handleBook}
          >
            {isBooking
              ? <><span className="spinner" style={{ borderTopColor:'white', borderColor:'rgba(255,255,255,.3)', width:18, height:18 }} /> Booking…</>
              : <><CheckCircle size={18} /> Confirm Appointment</>
            }
          </button>
        </div>
      </div>
    </div>
  );
};
