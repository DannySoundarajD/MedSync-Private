import React, { useEffect, useState } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { firestoreService, Appointment } from '../../services/firestoreService';
import { Check, X, AlertCircle } from 'lucide-react';
import './Doctor.css';

export const DoctorSlotRequestsScreen: React.FC = () => {
  const { currentUser } = useAuth();
  const [requests, setRequests] = useState<Appointment[]>([]);
  const [loading, setLoading] = useState(true);
  const [processingId, setProcessingId] = useState<string | null>(null);

  useEffect(() => {
    if (!currentUser?.uid) return;
    const unsub = firestoreService.getDoctorRequests(currentUser.uid, (reqs) => {
      setRequests(reqs);
      setLoading(false);
    });
    return () => unsub();
  }, [currentUser]);

  const handleAction = async (id: string, action: 'approved' | 'rejected') => {
    setProcessingId(id);
    try {
      await firestoreService.updateAppointmentStatus(id, action);
      // Real-time listener will remove it from list automatically
    } catch (err) {
      console.error(err);
    } finally {
      setProcessingId(null);
    }
  };

  if (loading) return <div className="screen-placeholder">Loading requests...</div>;

  return (
    <div className="doctor-dashboard fade-in">
      <div className="page-header">
        <h1>Appointment Requests</h1>
        <p>Review and manage patient booking requests ({requests.length} pending)</p>
      </div>

      <div className="requests-list">
        {requests.length === 0 ? (
          <div className="empty-state" style={{ padding: '3rem', textAlign: 'center', color: '#888' }}>
            <AlertCircle size={40} style={{ marginBottom: '1rem', opacity: 0.4 }} />
            <p>No pending requests at the moment.</p>
          </div>
        ) : (
          requests.map(req => (
            <div key={req.id} className="request-card">
              <div className="request-info">
                <h3>{req.patientName}</h3>
                <p><strong>Date:</strong> {req.date} • {req.time}</p>
                <p><strong>Symptoms:</strong> {req.patientSymptoms}</p>
                {req.patientHistory && <p><strong>History:</strong> {req.patientHistory}</p>}
                <span className={`priority-badge ${req.priority}`}>{req.priority}</span>
              </div>
              <div className="request-actions">
                <button
                  className="action-btn reject"
                  disabled={processingId === req.id}
                  onClick={() => handleAction(req.id, 'rejected')}
                >
                  <X size={18} /> Reject
                </button>
                <button
                  className="action-btn approve"
                  disabled={processingId === req.id}
                  onClick={() => handleAction(req.id, 'approved')}
                >
                  <Check size={18} /> Approve
                </button>
              </div>
            </div>
          ))
        )}
      </div>
    </div>
  );
};
