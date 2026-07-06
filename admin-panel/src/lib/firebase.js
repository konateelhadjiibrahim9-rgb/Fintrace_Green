import { initializeApp } from 'firebase/app';
import { 
  getAuth, 
  signInWithEmailAndPassword, 
  signOut as firebaseSignOut,
  onAuthStateChanged 
} from 'firebase/auth';

const firebaseConfig = {
  apiKey: "AIzaSyAeWGj-gdUt7h-n3Inui_iloc0U4Zg2SGc",
  authDomain: "fintrace-green-pro.firebaseapp.com",
  projectId: "fintrace-green-pro",
  storageBucket: "fintrace-green-pro.firebasestorage.app",
  messagingSenderId: "342190240660",
  appId: "1:342190240660:web:0528ce34659649066bd581",
  measurementId: "G-Y03HF67S18"
};

const app = initializeApp(firebaseConfig);
const auth = getAuth(app);

// Enable persistent auth
auth.persistence = 'LOCAL';

export { auth, signInWithEmailAndPassword, firebaseSignOut, onAuthStateChanged };
export default app;
