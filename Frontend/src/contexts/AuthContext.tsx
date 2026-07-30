import React, { createContext, useContext, useEffect, useState } from 'react';
import { onAuthStateChanged, User } from 'firebase/auth';
import { auth } from '../config/firebase';
import { MedSyncUser, UserRole } from '../models/UserModel';
import { authService } from '../services/authService';

interface AuthContextType {
  currentUser: MedSyncUser | null;
  isLoading: boolean;
  errorMessage: string | null;
  signIn: (email: string, pass: string) => Promise<boolean>;
  signUp: (email: string, pass: string, name: string, role: UserRole) => Promise<boolean>;
  signOut: () => Promise<void>;
}

const AuthContext = createContext<AuthContextType | undefined>(undefined);

export const AuthProvider: React.FC<{children: React.ReactNode}> = ({ children }) => {
  const [currentUser, setCurrentUser] = useState<MedSyncUser | null>(null);
  const [isLoading, setIsLoading] = useState(true);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);

  useEffect(() => {
    const unsubscribe = onAuthStateChanged(auth, async (user: User | null) => {
      setIsLoading(true);
      if (user) {
        const userData = await authService.getUserData(user.uid);
        setCurrentUser(userData);
      } else {
        setCurrentUser(null);
      }
      setIsLoading(false);
    });

    return unsubscribe;
  }, []);

  const signIn = async (email: string, pass: string) => {
    setIsLoading(true);
    setErrorMessage(null);
    try {
      const user = await authService.signIn(email, pass);
      setCurrentUser(user);
      return true;
    } catch (e: any) {
      setErrorMessage(e.message || "Failed to sign in");
      return false;
    } finally {
      setIsLoading(false);
    }
  };

  const signUp = async (email: string, pass: string, name: string, role: UserRole) => {
    setIsLoading(true);
    setErrorMessage(null);
    try {
      const user = await authService.signUp(email, pass, name, role);
      setCurrentUser(user);
      return true;
    } catch (e: any) {
      setErrorMessage(e.message || "Failed to sign up");
      return false;
    } finally {
      setIsLoading(false);
    }
  };

  const signOut = async () => {
    await authService.signOut();
    setCurrentUser(null);
  };

  return (
    <AuthContext.Provider value={{ currentUser, isLoading, errorMessage, signIn, signUp, signOut }}>
      {children}
    </AuthContext.Provider>
  );
};

export const useAuth = () => {
  const context = useContext(AuthContext);
  if (context === undefined) {
    throw new Error('useAuth must be used within an AuthProvider');
  }
  return context;
};
