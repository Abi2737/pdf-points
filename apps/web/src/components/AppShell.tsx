import React from 'react';
import { NavLink } from 'react-router-dom';
import { BookOpen, Mountain, Smartphone, Wifi, WifiOff } from 'lucide-react';
import { useAppContext } from '../data/repositoryContext';

export function AppShell({ children }: { children: React.ReactNode }) {
  const { isOnline, lang, setLang, repo } = useAppContext();

  return (
    <div className="app-shell">
      <header className="top-nav">
        <div className="top-nav-left">
          <NavLink to="/admin" className="brand">
            <img src="/assets/images/logo.png" alt="PdF Points" />
            <span>PdF Points</span>
          </NavLink>
          <nav className="nav-links" aria-label="Main navigation">
            <NavLink
              to="/admin"
              end
              className={({ isActive }) => `nav-link ${isActive ? 'active' : ''}`}
            >
              <Mountain size={15} />
              <span className="hide-sm">{lang === 'ro' ? 'Tabere Admin' : 'Admin Camps'}</span>
            </NavLink>
            <NavLink
              to="/admin/catalogs"
              className={({ isActive }) => `nav-link ${isActive ? 'active' : ''}`}
            >
              <BookOpen size={15} />
              <span className="hide-sm">{lang === 'ro' ? 'Catalog Sezon' : 'Season Catalog'}</span>
            </NavLink>
            <NavLink
              to="/instructor"
              className={({ isActive }) => `nav-link ${isActive ? 'active' : ''}`}
            >
              <Smartphone size={15} />
              <span className="hide-sm">{lang === 'ro' ? 'Instructor PWA' : 'Instructor PWA'}</span>
            </NavLink>
          </nav>
        </div>

        <div className="top-nav-right">
          <span className={`status-chip ${isOnline ? '' : 'offline'}`} title={`Backend: ${repo.backendName}`}>
            {isOnline ? <Wifi size={13} /> : <WifiOff size={13} />}
            <span>
              {isOnline
                ? repo.backendName === 'local'
                  ? 'Local Offline-First'
                  : 'Firebase Sync'
                : 'Offline Mode'}
            </span>
          </span>
          <button
            type="button"
            className="lang-toggle"
            onClick={() => setLang(lang === 'ro' ? 'en' : 'ro')}
            title="Switch language RO / EN"
          >
            {lang.toUpperCase()}
          </button>
        </div>
      </header>
      <main>{children}</main>
    </div>
  );
}
