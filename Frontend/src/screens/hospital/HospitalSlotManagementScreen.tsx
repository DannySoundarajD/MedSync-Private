import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { authService } from '../../services/authService';
import { firestoreService, HospitalSlot } from '../../services/firestoreService';
import { auditService } from '../../services/auditService';
import { MedSyncUser } from '../../models/UserModel';
import { Calendar, Clock, Plus, Trash2, ArrowLeft, Loader, CheckCircle, Users } from 'lucide-react';
import './Hospital.css';

const SPECIALIZATIONS = [
  'General Physician',
  'Cardiologist',
  'Dermatologist',
  'Orthopedic',
  'Pediatrician',
  'Neurologist',
  'Dentist',
];

export const HospitalSlotManagementScreen: React.FC = () => {
  const { currentUser } = useAuth();
  const navigate = useNavigate();

  const [allDoctors, setAllDoctors] = useState<MedSyncUser[]>([]);
  const [filteredDoctors, setFilteredDoctors] = useState<MedSyncUser[]>([]);
  const [slots, setSlots] = useState<HospitalSlot[]>([]);
  const [loadingDocs, setLoadingDocs] = useState(true);

  // Form States
  const [specialization, setSpecialization] = useState('');
  const [selectedDoctorId, setSelectedDoctorId] = useState('');
  const [selectedDate, setSelectedDate] = useState(new Date().toISOString().split('T')[0]);
  const [startTime, setStartTime] = useState('09:00 AM');
  const [endTime, setEndTime] = useState('05:00 PM');
  const [capacity, setCapacity] = useState('7');

  const [isSubmitting, setIsSubmitting] = useState(false);
  const [msg, setMsg] = useState('');

  useEffect(() => {
    // Log HIPAA Audit
    auditService.log({ action: 'viewed', resource: 'hospital_slot_management' });

    // Load Doctors
    authService.getAllDoctors().then(docs => {
      setAllDoctors(docs);
      setFilteredDoctors(docs);
      setLoadingDocs(false);
    });

    // Live Hospital Slots
    if (currentUser?.uid) {
      const unsub = firestoreService.getHospitalSlots(currentUser.uid, (data) => {
        setSlots(data);
      });
      return () => unsub();
    }
  }, [currentUser]);

  // Filter doctors when specialization changes
  useEffect(() => {
    if (!specialization) {
      setFilteredDoctors(allDoctors);
    } else {
      setFilteredDoctors(allDoctors.filter(d =>
        d.specialization?.toLowerCase() === specialization.toLowerCase()
      ));
    }
    setSelectedDoctorId('');
  }, [specialization, allDoctors]);

  const handleCreateSlot = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!selectedDoctorId || !currentUser?.uid) return;

    const docObj = allDoctors.find(d => d.uid === selectedDoctorId);
    if (!docObj) return;

    setIsSubmitting(true);
    setMsg('');

    try {
      await firestoreService.createHospitalSlot({
        hospitalId: currentUser.uid,
        hospitalName: currentUser.name,
        doctorId: docObj.uid,
        doctorName: docObj.name,
        specialization: docObj.specialization || specialization || 'General Physician',
        date: selectedDate,
        startTime,
        endTime,
        capacity: parseInt(capacity) || 7,
      });

      // Audit Log
      await auditService.log({
        action: 'created',
        resource: 'slots',
        extra: { doctorId: docObj.uid, date: selectedDate, capacity }
      });

      setMsg('Slot created successfully!');
      setTimeout(() => setMsg(''), 3000);
    } catch (err) {
      console.error(err);
    } finally {
      setIsSubmitting(false);
    }
  };

  const handleDeleteSlot = async (slotId: string) => {
    try {
      await firestoreService.deleteHospitalSlot(slotId);
      await auditService.log({ action: 'deleted', resource: 'slots', resourceId: slotId });
    } catch (err) {
      console.error(err);
    }
  };

  return (
    <div className="hospital-dashboard fade-in">
      <div className="page-header" style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
        <div>
          <button className="btn-secondary-sm" style={{ marginBottom: '0.75rem' }} onClick={() => navigate(-1)}>
            <ArrowLeft size={16} /> Back
          </button>
          <h1>Slot Management</h1>
          <p>Schedule doctor availability & token capacities for MedSync patient routing.</p>
        </div>
      </div>

      {msg && (
        <div style={{ background: 'rgba(16, 185, 129, 0.15)', border: '1px solid #10b981', color: '#10b981', padding: '1rem', borderRadius: '10px', marginBottom: '1.5rem', display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
          <CheckCircle size={20} /> {msg}
        </div>
      )}

      {/* ── Slot Creation Form ── */}
      <div className="section-card" style={{ padding: '2rem', marginBottom: '2rem' }}>
        <h3 style={{ marginTop: 0, marginBottom: '1.5rem', display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
          <Plus size={22} color="var(--primary-color)" /> Generate New Doctor Slot
        </h3>

        <form onSubmit={handleCreateSlot}>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(220px, 1fr))', gap: '1.25rem', marginBottom: '1.25rem' }}>
            <div className="form-group">
              <label style={{ fontWeight: 600, display: 'block', marginBottom: '0.5rem' }}>Filter Specialization</label>
              <select
                value={specialization}
                onChange={e => setSpecialization(e.target.value)}
                style={{ width: '100%', padding: '0.75rem', borderRadius: '8px', border: '1px solid var(--border-color)', background: '#1e293b', color: '#fff' }}
              >
                <option value="">All Specializations</option>
                {SPECIALIZATIONS.map(s => <option key={s} value={s}>{s}</option>)}
              </select>
            </div>

            <div className="form-group">
              <label style={{ fontWeight: 600, display: 'block', marginBottom: '0.5rem' }}>Select Doctor *</label>
              <select
                value={selectedDoctorId}
                onChange={e => setSelectedDoctorId(e.target.value)}
                style={{ width: '100%', padding: '0.75rem', borderRadius: '8px', border: '1px solid var(--border-color)', background: '#1e293b', color: '#fff' }}
                required
              >
                <option value="">-- Choose Doctor --</option>
                {filteredDoctors.map(d => (
                  <option key={d.uid} value={d.uid}>
                    Dr. {d.name} ({d.specialization || 'General'})
                  </option>
                ))}
              </select>
            </div>

            <div className="form-group">
              <label style={{ fontWeight: 600, display: 'block', marginBottom: '0.5rem' }}>Date *</label>
              <input
                type="date"
                value={selectedDate}
                min={new Date().toISOString().split('T')[0]}
                onChange={e => setSelectedDate(e.target.value)}
                style={{ width: '100%', padding: '0.75rem', borderRadius: '8px', border: '1px solid var(--border-color)', background: '#1e293b', color: '#fff' }}
                required
              />
            </div>
          </div>

          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(180px, 1fr))', gap: '1.25rem', marginBottom: '1.5rem' }}>
            <div className="form-group">
              <label style={{ fontWeight: 600, display: 'block', marginBottom: '0.5rem' }}>Start Time</label>
              <input
                type="text"
                value={startTime}
                onChange={e => setStartTime(e.target.value)}
                placeholder="09:00 AM"
                style={{ width: '100%', padding: '0.75rem', borderRadius: '8px', border: '1px solid var(--border-color)', background: '#1e293b', color: '#fff' }}
              />
            </div>

            <div className="form-group">
              <label style={{ fontWeight: 600, display: 'block', marginBottom: '0.5rem' }}>End Time</label>
              <input
                type="text"
                value={endTime}
                onChange={e => setEndTime(e.target.value)}
                placeholder="05:00 PM"
                style={{ width: '100%', padding: '0.75rem', borderRadius: '8px', border: '1px solid var(--border-color)', background: '#1e293b', color: '#fff' }}
              />
            </div>

            <div className="form-group">
              <label style={{ fontWeight: 600, display: 'block', marginBottom: '0.5rem' }}>Max Capacity (Tokens)</label>
              <input
                type="number"
                value={capacity}
                onChange={e => setCapacity(e.target.value)}
                min="1"
                max="50"
                style={{ width: '100%', padding: '0.75rem', borderRadius: '8px', border: '1px solid var(--border-color)', background: '#1e293b', color: '#fff' }}
                required
              />
            </div>
          </div>

          <button
            type="submit"
            disabled={isSubmitting || !selectedDoctorId}
            className="btn-primary"
            style={{ width: '100%', padding: '0.85rem', display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '0.5rem' }}
          >
            {isSubmitting ? <><Loader size={18} className="spin" /> Creating Slot...</> : <><Plus size={18} /> Create Slot Allocation</>}
          </button>
        </form>
      </div>

      {/* ── Active Slots List ── */}
      <div className="section-card" style={{ padding: '2rem' }}>
        <h3 style={{ marginTop: 0, marginBottom: '1.5rem', display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
          <Calendar size={20} color="#00897B" /> Scheduled Doctor Slots ({slots.length})
        </h3>

        {slots.length === 0 ? (
          <p style={{ color: '#888', textAlign: 'center', padding: '2rem' }}>No slots scheduled yet.</p>
        ) : (
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(280px, 1fr))', gap: '1rem' }}>
            {slots.map(slot => (
              <div
                key={slot.id}
                style={{
                  background: '#1e293b',
                  border: '1px solid var(--border-color)',
                  borderRadius: '12px',
                  padding: '1.25rem',
                  display: 'flex',
                  flexDirection: 'column',
                  justify: 'space-between'
                }}
              >
                <div>
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', marginBottom: '0.5rem' }}>
                    <h4 style={{ margin: 0, fontSize: '1.1rem' }}>Dr. {slot.doctorName}</h4>
                    <button
                      onClick={() => handleDeleteSlot(slot.id)}
                      style={{ background: 'none', border: 'none', color: '#ef4444', cursor: 'pointer', padding: '4px' }}
                      title="Delete Slot"
                    >
                      <Trash2 size={18} />
                    </button>
                  </div>
                  <p style={{ margin: '0 0 0.5rem 0', fontSize: '0.85rem', color: '#00897B', fontWeight: 600 }}>
                    {slot.specialization || 'General Physician'}
                  </p>

                  <div style={{ fontSize: '0.85rem', color: '#cbd5e1', display: 'flex', flexDirection: 'column', gap: '4px' }}>
                    <div>📅 {slot.date}</div>
                    <div>⏰ {slot.startTime} - {slot.endTime}</div>
                  </div>
                </div>

                <div style={{ marginTop: '1rem', paddingTop: '0.75rem', borderTop: '1px solid rgba(255,255,255,0.08)', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <span style={{ fontSize: '0.8rem', color: '#94a3b8' }}>Capacity</span>
                  <span className="priority-badge green">
                    {slot.bookedCount} / {slot.capacity} Booked
                  </span>
                </div>
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
};
