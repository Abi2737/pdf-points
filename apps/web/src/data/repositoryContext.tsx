import React, { createContext, useContext, useEffect, useMemo, useState } from 'react';
import type { AppLanguage } from '@pdf-points/shared';
import type { CampDataRepository } from './repository';
import { LocalCampRepository } from './localRepository';
import { FirebaseCampRepository } from './firebaseRepository';

interface AppContextValue {
  repo: CampDataRepository;
  version: number;
  isOnline: boolean;
  lang: AppLanguage;
  setLang: (lang: AppLanguage) => void;
}

const AppContext = createContext<AppContextValue | null>(null);

export function AppProvider({ children }: { children: React.ReactNode }) {
  const repo = useMemo<CampDataRepository>(() => {
    if (import.meta.env.VITE_DATA_BACKEND === 'firebase') {
      return new FirebaseCampRepository();
    }
    return new LocalCampRepository();
  }, []);

  const [version, setVersion] = useState(0);
  const [isOnline, setIsOnline] = useState(() =>
    typeof navigator !== 'undefined' ? navigator.onLine : true,
  );
  const [lang, setLang] = useState<AppLanguage>(() => {
    const saved = localStorage.getItem('pdf_points_lang');
    return saved === 'en' ? 'en' : 'ro';
  });

  useEffect(() => {
    return repo.subscribe(() => setVersion((v) => v + 1));
  }, [repo]);

  useEffect(() => {
    const handleOnline = () => setIsOnline(true);
    const handleOffline = () => setIsOnline(false);
    window.addEventListener('online', handleOnline);
    window.addEventListener('offline', handleOffline);
    return () => {
      window.removeEventListener('online', handleOnline);
      window.removeEventListener('offline', handleOffline);
    };
  }, []);

  const handleSetLang = (next: AppLanguage) => {
    setLang(next);
    localStorage.setItem('pdf_points_lang', next);
  };

  return (
    <AppContext.Provider value={{ repo, version, isOnline, lang, setLang: handleSetLang }}>
      {children}
    </AppContext.Provider>
  );
}

export function useAppContext(): AppContextValue {
  const ctx = useContext(AppContext);
  if (!ctx) throw new Error('useAppContext must be used inside AppProvider');
  return ctx;
}
