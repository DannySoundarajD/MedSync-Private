import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { firestoreService } from '../../services/firestoreService';
import { auditService } from '../../services/auditService';
import { Building2, Activity, HeartPulse, Wind, Stethoscope, ArrowLeft, Save, CheckCircle } from 'lucide-react';
import './Hospital.css';

export const ResourceManagementScreen: React.FC = () => {
  const { currentUser } = useAuth();
  const navigate = useNavigate();

  const [resources, setResources] = useState({
    generalBeds: 50,
    icuBeds: 10,
    ventilators: 5,
    oxygenUnits: 25,
    doctorsOnCall: 8,
  });

  const [isSaving, setIsSaving] = useState(false);
  const [msg, setMsg] = useState('');

  useEffect(() => {
    // Audit Log
    auditService.log({ action: 'viewed', resource: 'resource_management' });

    if (currentUser?.uid) {
      firestoreService.getHospitalResources(currentUser.uid).then((data: any) => {
        if (data) {
          setResources(prev => ({ ...prev, ...data }));
        }
      });
    }
  }, [currentUser]);

  const updateResource = (key: keyof typeof resources, delta: number) => {
    setResources(prev => {
      const updated = { ...prev, [key]: Math.max(0, prev[key] + delta) };
      // Sync immediately to Firestore
      if (currentUser?.uid) {
        firestoreService.updateHospitalResources(currentUser.uid, updated);
      }
      return updated;
    });
  };

  const handleSave = async () => {
    if (!currentUser?.uid) return;
    setIsSaving(true);
    try {
      await firestoreService.updateHospitalResources(currentUser.uid, resources);
      await auditService.log({ action: 'updated', resource: 'hospital_capacity', extra: resources });
      setMsg('Capacity updated successfully in real-time!');
      setTimeout(() => setMsg(''), 3000);
    } catch (err) {
      console.error(err);
    } finally {
      setIsSaving(false);
    }
  };

  return (
    <div className="hospital-dashboard fade-in">
      <div className="page-header" style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
        <div>
          <button className="btn-secondary-sm" style={{ marginBottom: '0.75rem' }} onClick={() => navigate(-1)}>
            <ArrowLeft size={16} /> Back
          </button>
          <h1>Resource & Facility Management</h1>
          <p>Real-time hospital bed and equipment capacity tracking for MedSync emergency routing.</p>
        </div>
        <button className="btn-primary" onClick={handleSave} disabled={isSaving} style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
          <Save size={18} /> {isSaving ? 'Saving...' : 'Save Capacity Status'}
        </button>
      </div>

      {msg && (
        <div style={{ background: 'rgba(16, 185, 129, 0.15)', border: '1px solid #10b981', color: '#10b981', padding: '1rem', borderRadius: '10px', marginBottom: '1.5rem', display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
          <CheckCircle size={20} /> {msg}
        </div>
      )}

      <div className="stats-grid" style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(240px, 1fr))', gap: '1.25rem' }}>
        {/* General Ward Beds */}
        <div className="resource-card" style={{ background: '#1e293b', border: '1px solid var(--border-color)', borderRadius: '12px', padding: '1.5rem', textAlign: 'center' }}>
          <Building2 size={36} color="#3b82f6" style={{ marginBottom: '0.5rem' }} />
          <h3 style={{ margin: '0 0 0.5rem 0' }}>General Ward Beds</h3>
          <div className="counter" style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '1rem', marginTop: '1rem' }}>
            <button className="btn-secondary-sm" style={{ width: '36px', height: '36px', fontSize: '1.2rem', padding: 0 }} onClick={() => updateResource('generalBeds', -1)}>-</button>
            <span style={{ fontSize: '1.75rem', fontWeight: 800 }}>{resources.generalBeds}</span>
            <button className="btn-secondary-sm" style={{ width: '36px', height: '36px', fontSize: '1.2rem', padding: 0 }} onClick={() => updateResource('generalBeds', 1)}>+</button>
          </div>
        </div>

        {/* ICU Beds */}
        <div className="resource-card" style={{ background: '#1e293b', border: '1px solid var(--border-color)', borderRadius: '12px', padding: '1.5rem', textAlign: 'center' }}>
          <Activity size={36} color="#ef4444" style={{ marginBottom: '0.5rem' }} />
          <h3 style={{ margin: '0 0 0.5rem 0' }}>ICU Beds</h3>
          <div className="counter" style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '1rem', marginTop: '1rem' }}>
            <button className="btn-secondary-sm" style={{ width: '36px', height: '36px', fontSize: '1.2rem', padding: 0 }} onClick={() => updateResource('icuBeds', -1)}>-</button>
            <span style={{ fontSize: '1.75rem', fontWeight: 800, color: '#ef4444' }}>{resources.icuBeds}</span>
            <button className="btn-secondary-sm" style={{ width: '36px', height: '36px', fontSize: '1.2rem', padding: 0 }} onClick={() => updateResource('icuBeds', 1)}>+</button>
          </div>
        </div>

        {/* Ventilator Units */}
        <div className="resource-card" style={{ background: '#1e293b', border: '1px solid var(--border-color)', borderRadius: '12px', padding: '1.5rem', textAlign: 'center' }}>
          <HeartPulse size={36} color="#8b5cf6" style={{ marginBottom: '0.5rem' }} />
          <h3 style={{ margin: '0 0 0.5rem 0' }}>Ventilators</h3>
          <div className="counter" style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '1rem', marginTop: '1rem' }}>
            <button className="btn-secondary-sm" style={{ width: '36px', height: '36px', fontSize: '1.2rem', padding: 0 }} onClick={() => updateResource('ventilators', -1)}>-</button>
            <span style={{ fontSize: '1.75rem', fontWeight: 800 }}>{resources.ventilators}</span>
            <button className="btn-secondary-sm" style={{ width: '36px', height: '36px', fontSize: '1.2rem', padding: 0 }} onClick={() => updateResource('ventilators', 1)}>+</button>
          </div>
        </div>

        {/* Oxygen Supply */}
        <div className="resource-card" style={{ background: '#1e293b', border: '1px solid var(--border-color)', borderRadius: '12px', padding: '1.5rem', textAlign: 'center' }}>
          <Wind size={36} color="#06b6d4" style={{ marginBottom: '0.5rem' }} />
          <h3 style={{ margin: '0 0 0.5rem 0' }}>Oxygen Supply Units</h3>
          <div className="counter" style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '1rem', marginTop: '1rem' }}>
            <button className="btn-secondary-sm" style={{ width: '36px', height: '36px', fontSize: '1.2rem', padding: 0 }} onClick={() => updateResource('oxygenUnits', -1)}>-</button>
            <span style={{ fontSize: '1.75rem', fontWeight: 800 }}>{resources.oxygenUnits}</span>
            <button className="btn-secondary-sm" style={{ width: '36px', height: '36px', fontSize: '1.2rem', padding: 0 }} onClick={() => updateResource('oxygenUnits', 1)}>+</button>
          </div>
        </div>

        {/* On Call Doctors */}
        <div className="resource-card" style={{ background: '#1e293b', border: '1px solid var(--border-color)', borderRadius: '12px', padding: '1.5rem', textAlign: 'center' }}>
          <Stethoscope size={36} color="#10b981" style={{ marginBottom: '0.5rem' }} />
          <h3 style={{ margin: '0 0 0.5rem 0' }}>Doctors On Call</h3>
          <div className="counter" style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '1rem', marginTop: '1rem' }}>
            <button className="btn-secondary-sm" style={{ width: '36px', height: '36px', fontSize: '1.2rem', padding: 0 }} onClick={() => updateResource('doctorsOnCall', -1)}>-</button>
            <span style={{ fontSize: '1.75rem', fontWeight: 800, color: '#10b981' }}>{resources.doctorsOnCall}</span>
            <button className="btn-secondary-sm" style={{ width: '36px', height: '36px', fontSize: '1.2rem', padding: 0 }} onClick={() => updateResource('doctorsOnCall', 1)}>+</button>
          </div>
        </div>
      </div>
    </div>
  );
};
