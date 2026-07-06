import { createContext, useContext, useState, useEffect } from 'react';
import { authApi } from '../lib/api';
import { auth, signInWithEmailAndPassword, firebaseSignOut } from '../lib/firebase';
import { onAuthStateChanged } from 'firebase/auth';

const AuthContext = createContext(null);

export function AuthProvider({ children }) {
  const [admin, setAdmin] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const unsubscribe = onAuthStateChanged(auth, async (firebaseUser) => {
      if (firebaseUser) {
        try {
          // Get admin metadata from backend using Firebase token
          const token = await firebaseUser.getIdToken();
          const res = await fetch(`${import.meta.env.VITE_API_URL || 'http://localhost:3000/api'}/auth/me`, {
            headers: {
              'Authorization': `Bearer ${token}`,
              'Content-Type': 'application/json'
            }
          });
          
          if (res.ok) {
            const data = await res.json();
            setAdmin(data.data);
            console.log('[AuthContext] Admin profile loaded:', data.data.email);
          } else {
            console.error('[AuthContext] Failed to fetch admin profile:', await res.text());
            setAdmin(null);
          }
        } catch (err) {
          console.error('[AuthContext] Error fetching admin profile:', err);
          setAdmin(null);
        }
      } else {
        console.log('[AuthContext] Firebase user signed out');
        setAdmin(null);
      }
      setLoading(false);
    });

    return () => unsubscribe();
  }, []);

  const login = async (email, password) => {
    console.log('[AuthContext] Attempting login with:', email);
    // Sign in with Firebase Auth
    const userCredential = await signInWithEmailAndPassword(auth, email, password);
    console.log('[AuthContext] Firebase auth successful');
    
    // Get the ID token
    const token = await userCredential.user.getIdToken();
    console.log('[AuthContext] Firebase token obtained');
    
    // Store token in localStorage for API calls
    localStorage.setItem('admin_token', token);
    localStorage.setItem('admin_user', JSON.stringify({
      uid: userCredential.user.uid,
      email: userCredential.user.email,
      displayName: userCredential.user.displayName
    }));
    console.log('[AuthContext] Token stored in localStorage');
    
    // Fetch admin profile from backend
    const res = await authApi.getProfile();
    setAdmin(res.data);
    console.log('[AuthContext] Backend profile loaded:', res.data.email);
    
    return res.data;
  };

  const logout = async () => {
    console.log('[AuthContext] Logging out');
    // Sign out from Firebase Auth
    await firebaseSignOut(auth);
    
    // Clear local storage
    localStorage.removeItem('admin_token');
    localStorage.removeItem('admin_user');
    setAdmin(null);
    console.log('[AuthContext] Logout complete');
  };

  return (
    <AuthContext.Provider value={{ admin, loading, login, logout, isAuthenticated: !!admin }}>
      {children}
    </AuthContext.Provider>
  );
}

export const useAuth = () => {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth must be used within AuthProvider');
  return ctx;
};
