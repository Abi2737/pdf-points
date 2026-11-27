import { BrowserRouter, HashRouter, Navigate, Route, Routes } from 'react-router-dom';
import { AppProvider } from './data/repositoryContext';
import { AppShell } from './components/AppShell';
import { CampsListPage } from './features/admin/CampsListPage';
import { CampWorkspacePage } from './features/admin/CampWorkspacePage';
import { SeasonCatalogPage } from './features/admin/SeasonCatalogPage';
import { InstructorPwaPage } from './features/instructor-pwa/InstructorPwaPage';

const useHashRouting =
  typeof window !== 'undefined' &&
  (window.location.protocol === 'file:' ||
    window.location.protocol === 'about:' ||
    window.location.origin === 'null' ||
    window.location.pathname.endsWith('.html'));

export function App() {
  const Router = useHashRouting ? HashRouter : BrowserRouter;

  return (
    <AppProvider>
      <Router>
        <AppShell>
          <Routes>
            <Route path="/" element={<Navigate to="/admin" replace />} />
            <Route path="/admin" element={<CampsListPage />} />
            <Route path="/admin/camps/:campId" element={<CampWorkspacePage />} />
            <Route path="/admin/catalogs" element={<SeasonCatalogPage />} />
            <Route path="/instructor" element={<InstructorPwaPage />} />
            <Route path="*" element={<Navigate to="/admin" replace />} />
          </Routes>
        </AppShell>
      </Router>
    </AppProvider>
  );
}
