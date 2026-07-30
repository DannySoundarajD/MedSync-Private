import { collection, query, where, getDocs, doc, getDoc, setDoc } from "firebase/firestore";
import { db, auth } from "../config/firebase";
import { HospitalInfo } from "../models/HospitalModel";
import { PatientDetails, PriorityLevel } from "../models/PatientModel";
import { aiService } from "./aiService";

export const healthService = {
  async fetchHospitals(): Promise<HospitalInfo[]> {
    const q = query(collection(db, "users"), where("role", "==", "hospital"));
    const snapshot = await getDocs(q);
    
    return snapshot.docs.map(doc => {
      const data = doc.data();
      const capacity = data.capacity || {};
      return {
        id: doc.id,
        name: data.name || "Unknown Hospital",
        location: data.address?.city || "Unknown Location",
        availableBeds: parseInt(capacity.beds || "0"),
        totalBeds: parseInt(capacity.beds || "0"),
        freeDoctors: parseInt(capacity.doctors || "0"),
        totalDoctors: parseInt(capacity.doctors || "0"),
        estimatedWaitTime: 15,
        icuAvailable: data.facilities?.includes("ICU") ? 1 : 0
      };
    });
  },

  async loadPatientData(): Promise<PatientDetails | null> {
    const user = auth.currentUser;
    if (!user) return null;

    // Read from 'users' collection (same place registerPatient writes to)
    const docRef = doc(db, "users", user.uid);
    const docSnap = await getDoc(docRef);
    if (docSnap.exists()) {
      return docSnap.data() as PatientDetails;
    }
    return null;
  },

  async registerPatient(name: string, age: number, symptoms: string, history: string, precomputedAnalysis?: any): Promise<PatientDetails> {
    const user = auth.currentUser;
    if (!user) throw new Error("No user logged in");

    let analysis = precomputedAnalysis;
    if (!analysis) {
        analysis = await aiService.analyzeSymptoms(symptoms, age, history);
    }
    
    const timestampStr = Date.now().toString().substring(10);
    const tokenId = analysis.priority === PriorityLevel.red ? `SOS-${timestampStr}` : `Q-${timestampStr}`;

    const patientData: PatientDetails = {
      id: user.uid,
      name,
      age,
      symptoms,
      history,
      analysis,
      registrationTime: new Date().toISOString(),
      tokenId
    };

    const userDoc = doc(db, 'users', user.uid);
    await setDoc(userDoc, { ...patientData, dob: '2000-01-01' }, { merge: true });

    return patientData;
  }
};
