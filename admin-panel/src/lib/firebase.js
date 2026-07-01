import { initializeApp } from 'firebase/app';
import { getAuth, signInWithEmailAndPassword, signOut as firebaseSignOut } from 'firebase/auth';

// Firebase configuration from Firebase Console
const firebaseConfig = {
  apiKey: "AIzaSyATxvfJ_R2Xekw96yE3y_RyPNHAS3rBGPE",
  authDomain: "fintrace-green-pro.firebaseapp.com",
  projectId: "fintrace-green-pro",
  storageBucket: "fintrace-green-pro.firebasestorage.app",
  messagingSenderId: "342190240660",
  appId: "1:342190240660:android:c5ef688e015635106bd581"
};

// Initialize Firebase
const app = initializeApp(firebaseConfig);
const auth = getAuth(app);

// Set persistence to LOCAL (survives browser restart)
auth.setPersistence('LOCAL');

export { app, auth, signInWithEmailAndPassword, firebaseSignOut };
