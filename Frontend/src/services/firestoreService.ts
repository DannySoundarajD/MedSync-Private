import {
  collection, doc, addDoc, updateDoc, deleteDoc, getDocs, getDoc, setDoc,
  query, where, onSnapshot, serverTimestamp
} from 'firebase/firestore';
import { db } from '../config/firebase';

export interface Appointment {
  id: string;
  patientId: string;
  patientName: string;
  patientSymptoms: string;
  patientHistory: string;
  patientAge: number;
  doctorId: string;
  doctorName: string;
  hospitalName: string;
  date: string;
  time: string;
  status: 'pending' | 'approved' | 'rejected' | 'completed';
  priority: string;
  ai_remedy?: string;
  ai_medicine?: string;
  doctor_opinion?: string;
  tokenId?: string;
  createdAt?: any;
}

export interface HospitalSlot {
  id: string;
  hospitalId: string;
  hospitalName: string;
  doctorId: string;
  doctorName: string;
  specialization?: string;
  date: string;
  startTime: string;
  endTime: string;
  capacity: number;
  bookedCount: number;
  createdAt?: any;
}

export interface MedicalRecord {
  id: string;
  hospitalId: string;
  patientId: string;
  patientName: string;
  patientAccountId?: string;
  doctorId: string;
  doctorName: string;
  doctorSpecialization?: string;
  diagnosis: string;
  testResults?: string;
  prescription?: string;
  notes?: string;
  vitals?: {
    blood_pressure?: string;
    pulse?: string;
    temperature?: string;
    spo2?: string;
  };
  status: 'awaiting_doctor_validation' | 'approved' | 'finalized' | 'rejected' | 'rejected_needs_reupload';
  createdAt?: any;
}

// Sort helper — newest first, works on Firestore Timestamp or missing value
const byNewest = (a: any, b: any) => {
  const aTime = a.createdAt?.toMillis?.() ?? 0;
  const bTime = b.createdAt?.toMillis?.() ?? 0;
  return bTime - aTime;
};

export const firestoreService = {
  // ─── Appointments ──────────────────────────────────────────────

  /** Patient books an appointment with a doctor */
  async createAppointment(data: Omit<Appointment, 'id' | 'createdAt'>): Promise<string> {
    const ref = await addDoc(collection(db, 'appointments'), {
      ...data,
      status: 'pending',
      createdAt: serverTimestamp(),
    });
    return ref.id;
  },

  /** Live stream of a doctor's PENDING requests */
  getDoctorRequests(
    doctorId: string,
    onUpdate: (appts: Appointment[]) => void
  ): () => void {
    const q = query(
      collection(db, 'appointments'),
      where('doctorId', '==', doctorId)
    );
    return onSnapshot(q, snap => {
      const all = snap.docs.map(d => ({ id: d.id, ...d.data() } as Appointment));
      onUpdate(all.filter(a => a.status === 'pending').sort(byNewest));
    });
  },

  /** Live stream of a doctor's APPROVED appointments */
  getDoctorAppointments(
    doctorId: string,
    onUpdate: (appts: Appointment[]) => void
  ): () => void {
    const q = query(
      collection(db, 'appointments'),
      where('doctorId', '==', doctorId)
    );
    return onSnapshot(q, snap => {
      const all = snap.docs.map(d => ({ id: d.id, ...d.data() } as Appointment));
      onUpdate(all.filter(a => a.status === 'approved').sort(byNewest));
    });
  },

  /** Doctor approves or rejects an appointment */
  async updateAppointmentStatus(
    appointmentId: string,
    status: 'approved' | 'rejected',
    doctorOpinion?: string
  ): Promise<void> {
    await updateDoc(doc(db, 'appointments', appointmentId), {
      status,
      ...(doctorOpinion ? { doctor_opinion: doctorOpinion } : {}),
    });
  },

  /** Doctor saves final review */
  async completeReview(
    appointmentId: string,
    doctorOpinion: string,
    aiRemedy: string,
    aiMedicine: string
  ): Promise<void> {
    await updateDoc(doc(db, 'appointments', appointmentId), {
      status: 'completed',
      doctor_opinion: doctorOpinion,
      ai_remedy: aiRemedy,
      ai_medicine: aiMedicine,
    });
  },

  /** Get a single appointment by ID */
  async getAppointment(appointmentId: string): Promise<Appointment | null> {
    const snap = await getDoc(doc(db, 'appointments', appointmentId));
    if (!snap.exists()) return null;
    return { id: snap.id, ...snap.data() } as Appointment;
  },

  /** Live stream of all unique patients assigned to a doctor */
  getDoctorPatients(
    doctorId: string,
    onUpdate: (appts: Appointment[]) => void
  ): () => void {
    const q = query(
      collection(db, 'appointments'),
      where('doctorId', '==', doctorId)
    );
    return onSnapshot(q, snap => {
      const all = snap.docs.map(d => ({ id: d.id, ...d.data() } as Appointment)).sort(byNewest);
      const seen = new Set<string>();
      const patients: Appointment[] = [];
      all.forEach(appt => {
        if (!seen.has(appt.patientId)) {
          seen.add(appt.patientId);
          patients.push(appt);
        }
      });
      onUpdate(patients);
    });
  },

  /** Get available time slots for a doctor on a given date */
  async getAvailableSlots(doctorId: string, date: string): Promise<string[]> {
    const allSlots = ['09:00 AM', '10:00 AM', '11:00 AM', '12:00 PM', '02:00 PM', '03:00 PM', '04:00 PM', '05:00 PM'];
    const q = query(
      collection(db, 'appointments'),
      where('doctorId', '==', doctorId)
    );
    const snap = await getDocs(q);
    const bookedTimes = snap.docs
      .map(d => d.data())
      .filter(d => d.date === date && (d.status === 'pending' || d.status === 'approved'))
      .map(d => d.time as string);
    return allSlots.filter(s => !bookedTimes.includes(s));
  },

  /** Live stream of a patient's appointment history */
  getPatientAppointments(
    patientId: string,
    onUpdate: (appts: Appointment[]) => void
  ): () => void {
    const q = query(
      collection(db, 'appointments'),
      where('patientId', '==', patientId)
    );
    return onSnapshot(q, snap => {
      const all = snap.docs.map(d => ({ id: d.id, ...d.data() } as Appointment));
      onUpdate(all.sort(byNewest));
    });
  },

  // ─── Hospital Slot Management ────────────────────────────────────

  async createHospitalSlot(slot: Omit<HospitalSlot, 'id' | 'bookedCount' | 'createdAt'>): Promise<string> {
    const ref = await addDoc(collection(db, 'slots'), {
      ...slot,
      bookedCount: 0,
      createdAt: serverTimestamp(),
    });
    return ref.id;
  },

  getHospitalSlots(hospitalId: string, onUpdate: (slots: HospitalSlot[]) => void): () => void {
    const q = query(collection(db, 'slots'), where('hospitalId', '==', hospitalId));
    return onSnapshot(q, snap => {
      const all = snap.docs.map(d => ({ id: d.id, ...d.data() } as HospitalSlot));
      onUpdate(all.sort(byNewest));
    });
  },

  async deleteHospitalSlot(slotId: string): Promise<void> {
    await deleteDoc(doc(db, 'slots', slotId));
  },

  // ─── Medical Records / HIPAA ──────────────────────────────────────

  async createMedicalRecord(record: Omit<MedicalRecord, 'id' | 'createdAt'>): Promise<string> {
    const ref = await addDoc(collection(db, 'medical_records'), {
      ...record,
      createdAt: serverTimestamp(),
    });
    return ref.id;
  },

  getHospitalMedicalRecords(hospitalId: string, onUpdate: (records: MedicalRecord[]) => void): () => void {
    const q = query(collection(db, 'medical_records'), where('hospitalId', '==', hospitalId));
    return onSnapshot(q, snap => {
      const all = snap.docs.map(d => ({ id: d.id, ...d.data() } as MedicalRecord));
      onUpdate(all.sort(byNewest));
    });
  },

  async updateMedicalRecordStatus(recordId: string, status: MedicalRecord['status']): Promise<void> {
    await updateDoc(doc(db, 'medical_records', recordId), { status });
  },

  // ─── Hospital Resource Capacity ───────────────────────────────────

  async getHospitalResources(hospitalId: string): Promise<Record<string, number>> {
    const snap = await getDoc(doc(db, 'users', hospitalId));
    if (snap.exists()) {
      return snap.data().resources || {
        generalBeds: 50,
        icuBeds: 10,
        ventilators: 5,
        oxygenUnits: 25,
        doctorsOnCall: 8
      };
    }
    return { generalBeds: 50, icuBeds: 10, ventilators: 5, oxygenUnits: 25, doctorsOnCall: 8 };
  },

  async updateHospitalResources(hospitalId: string, resources: Record<string, number>): Promise<void> {
    await setDoc(doc(db, 'users', hospitalId), { resources }, { merge: true });
  }
};
