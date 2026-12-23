import { initializeApp } from 'firebase/app';
import { 
  getAuth, 
  signInWithEmailAndPassword, 
  signOut as firebaseSignOut,
  onAuthStateChanged 
} from 'firebase/auth';

const firebaseConfig = {
  apiKey: import.meta.env.VITE_FIREBASE_API_KEY,
  authDomain: import.meta.env.VITE_FIREBASE_AUTH_DOMAIN,
  projectId: import.meta.env.VITE_FIREBASE_PROJECT_ID,
  storageBucket: import.meta.env.VITE_FIREBASE_STORAGE_BUCKET,
  messagingSenderId: import.meta.env.VITE_FIREBASE_MESSAGING_SENDER_ID,
  appId: import.meta.env.VITE_FIREBASE_APP_ID,
  measurementId: import.meta.env.VITE_FIREBASE_MEASUREMENT_ID,
};

const fintraceEnvironment = import.meta.env.VITE_FINTRACE_ENV || 'production';
const expectedProjectByEnvironment = Object.freeze({
  production: 'fintrace-green-pro',
  staging: 'fintrace-green-staging',
});

const requiredConfig = [
  'apiKey',
  'authDomain',
  'projectId',
  'storageBucket',
  'messagingSenderId',
  'appId',
];

const missingConfig = requiredConfig.filter((key) => !firebaseConfig[key]);
if (missingConfig.length > 0) {
  throw new Error(
    `Configuration Firebase Admin incomplète: ${missingConfig.join(', ')}`,
  );
}

const expectedProjectId = expectedProjectByEnvironment[fintraceEnvironment];
if (!expectedProjectId || firebaseConfig.projectId !== expectedProjectId) {
  throw new Error('La configuration Firebase ne correspond pas à l’environnement FinTrace déclaré.');
}

const app = initializeApp(firebaseConfig);
const auth = getAuth(app);

export { auth, signInWithEmailAndPassword, firebaseSignOut, onAuthStateChanged };
export default app;
