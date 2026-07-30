import { collection, addDoc, serverTimestamp } from 'firebase/firestore';
import { auth, db } from '../config/firebase';

/// HIPAA §164.312(b) — Audit Controls
/// Logs every PHI access, modification, or deletion with who/when/what.
export const auditService = {
  async log(params: {
    action: string;
    resource: string;
    resourceId?: string;
    patientId?: string;
    extra?: Record<string, any>;
  }): Promise<void> {
    try {
      const user = auth.currentUser;
      await addDoc(collection(db, 'audit_logs'), {
        userId: user?.uid || 'unknown',
        userEmail: user?.email || 'unknown',
        action: params.action, // e.g. 'viewed', 'created', 'updated', 'deleted'
        resource: params.resource, // e.g. 'medical_records', 'slots', 'resources'
        resourceId: params.resourceId || null,
        patientId: params.patientId || null,
        timestamp: serverTimestamp(),
        extra: params.extra || {},
      });
    } catch (error) {
      // Audit failures must never crash the app, but should be silent-failed
      // In production, forward to a centralized SIEM / logging service
      console.warn('Audit log failed silently (expected behavior):', error);
    }
  }
};
