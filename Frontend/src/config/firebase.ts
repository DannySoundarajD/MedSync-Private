import { initializeApp } from "firebase/app";
import { getAuth } from "firebase/auth";
import { getFirestore } from "firebase/firestore";

// Firebase config — copied from MedSync Flutter: firebase_options.dart (web config)
// Project: medsync-nxtgen-5579
const firebaseConfig = {
  apiKey: "AIzaSyAeena8yx9W8jS59HBbRQ3HpsWHHgLvUvI",
  authDomain: "medsync-nxtgen-5579.firebaseapp.com",
  projectId: "medsync-nxtgen-5579",
  storageBucket: "medsync-nxtgen-5579.firebasestorage.app",
  messagingSenderId: "136908543089",
  appId: "1:136908543089:web:32908eb7b6854e4b7ab7d0"
};

const app = initializeApp(firebaseConfig);
export const auth = getAuth(app);
export const db = getFirestore(app);
