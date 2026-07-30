import { 
  createUserWithEmailAndPassword, 
  signInWithEmailAndPassword, 
  signOut as firebaseSignOut 
} from "firebase/auth";
import { doc, getDoc, setDoc, updateDoc, collection, query, where, getDocs } from "firebase/firestore";
import { auth, db } from "../config/firebase";
import { MedSyncUser, UserRole } from "../models/UserModel";

export const authService = {
  async getUserData(uid: string): Promise<MedSyncUser | null> {
    const docRef = doc(db, "users", uid);
    const docSnap = await getDoc(docRef);
    if (docSnap.exists()) {
      const data = docSnap.data();
      if (!data.accountId) {
        await updateDoc(docRef, { accountId: uid });
        data.accountId = uid;
      }
      return data as MedSyncUser;
    }
    return null;
  },

  async signUp(email: string, password: string, name: string, role: UserRole, extraData?: Partial<MedSyncUser>): Promise<MedSyncUser> {
    const credential = await createUserWithEmailAndPassword(auth, email, password);
    const user = credential.user;
    
    const newUser: MedSyncUser = {
      uid: user.uid,
      accountId: user.uid,
      email,
      name,
      role,
      ...extraData
    };

    await setDoc(doc(db, "users", user.uid), newUser);
    return newUser;
  },

  async signIn(email: string, password: string): Promise<MedSyncUser | null> {
    const credential = await signInWithEmailAndPassword(auth, email, password);
    return this.getUserData(credential.user.uid);
  },

  async updateUserData(user: MedSyncUser): Promise<void> {
    const userRef = doc(db, "users", user.uid);
    await updateDoc(userRef, { ...user });
  },

  async signOut(): Promise<void> {
    await firebaseSignOut(auth);
  },

  async getAllDoctors(): Promise<MedSyncUser[]> {
    const q = query(collection(db, "users"), where("role", "==", UserRole.doctor));
    const querySnapshot = await getDocs(q);
    return querySnapshot.docs.map(doc => doc.data() as MedSyncUser);
  },

  async getAllHospitals(): Promise<MedSyncUser[]> {
    const q = query(collection(db, "users"), where("role", "==", UserRole.hospital));
    const querySnapshot = await getDocs(q);
    return querySnapshot.docs.map(doc => doc.data() as MedSyncUser);
  },

  async getAllPatients(): Promise<MedSyncUser[]> {
    const q = query(collection(db, "users"), where("role", "==", UserRole.patient));
    const querySnapshot = await getDocs(q);
    return querySnapshot.docs.map(doc => doc.data() as MedSyncUser);
  }
};
