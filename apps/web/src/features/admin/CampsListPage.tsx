import React, { useEffect, useRef, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import {
  Calendar,
  FileSpreadsheet,
  Lock,
  Plus,
  Sparkles,
  Upload,
} from 'lucide-react';
import {
  DEFAULT_SEASON_CATALOG,
  importCampFromExcel,
  POIANA_BRASOV_DEFAULT_LIFTS,
} from '@pdf-points/shared';
import type { Camp, CampType, PricingCategory, SeasonCatalog } from '@pdf-points/shared';
import { useAppContext } from '../../data/repositoryContext';

const CAMP_TYPE_META: Record<CampType, { label: string; image: string; badgeClass: string }> = {
  adult_ski: {
    label: 'Schi Adulți',
    image: '/assets/images/defaultCampImages/skiCamp.jpg',
    badgeClass: 'badge-spruce',
  },
  adult_snowboard: {
    label: 'Snowboard',
    image: '/assets/images/defaultCampImages/snowboardCamp.jpg',
    badgeClass: 'badge-sky',
  },
  adult_mixed: {
    label: 'Schi & Snowboard',
    image: '/assets/images/defaultCampImages/skiCamp.jpg',
    badgeClass: 'badge-spruce',
  },
  adolescents: {
    label: 'Adolescenți',
    image: '/assets/images/defaultCampImages/adolescentsCamp.jpg',
    badgeClass: 'badge-sky',
  },
  kids: {
    label: 'Copii (A + C)',
    image: '/assets/images/defaultCampImages/otherCamp.jpeg',
    badgeClass: 'badge-emerald',
  },
  ski_touring: {
    label: 'Ski de Tură',
    image: '/assets/images/defaultCampImages/skiTourCamp.jpg',
    badgeClass: 'badge-amber',
  },
};

function generateSkiDays(startDate: string, count: number): string[] {
  const days: string[] = [];
  const start = new Date(`${startDate}T12:00:00Z`);
  for (let i = 0; i < count; i++) {
    const d = new Date(start.getTime() + i * 86400000);
    days.push(d.toISOString().slice(0, 10));
  }
  return days;
}

export function CampsListPage() {
  const { repo, version } = useAppContext();
  const navigate = useNavigate();
  const fileInputRef = useRef<HTMLInputElement>(null);

  const [camps, setCamps] = useState<Camp[]>([]);
  const [seasons, setSeasons] = useState<SeasonCatalog[]>([DEFAULT_SEASON_CATALOG]);
  const [importing, setImporting] = useState(false);
  const [importError, setImportError] = useState<string | null>(null);
  const [showCreate, setShowCreate] = useState(false);

  // Create form state
  const [name, setName] = useState('');
  const [campType, setCampType] = useState<CampType>('adult_ski');
  const [joinCode, setJoinCode] = useState('pdfiarna');
  const [startDate, setStartDate] = useState(() => new Date().toISOString().slice(0, 10));
  const [numDays, setNumDays] = useState(4);
  const [seasonId, setSeasonId] = useState(DEFAULT_SEASON_CATALOG.id);

  useEffect(() => {
    void (async () => {
      const [c, s] = await Promise.all([repo.listCamps(), repo.listSeasons()]);
      setCamps(c);
      if (s.length > 0) {
        setSeasons(s);
        setSeasonId(s[0].id);
      }
    })();
  }, [repo, version]);

  const handleExcelFileChange = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    setImportError(null);
    setImporting(true);
    try {
      const buf = await file.arrayBuffer();
      const imported = await importCampFromExcel(buf);
      const created = await repo.createCampFromExcel(imported);
      navigate(`/admin/camps/${created.id}`);
    } catch (err) {
      setImportError(err instanceof Error ? err.message : 'Nu am putut citi fișierul Excel.');
    } finally {
      setImporting(false);
      e.target.value = '';
    }
  };

  const handleCreateCamp = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim()) return;
    const season = seasons.find((s) => s.id === seasonId) ?? DEFAULT_SEASON_CATALOG;
    const pricingCategory: PricingCategory = campType === 'kids' ? 'C' : 'A';
    const now = new Date().toISOString();
    const id = `camp-${crypto.randomUUID().slice(0, 8)}`;
    const campCode = `${name.toLowerCase().replace(/[^a-z0-9]+/g, '-').slice(0, 22)}-${Math.floor(100 + Math.random() * 900)}`;

    const camp: Camp = {
      id,
      name: name.trim(),
      campCode,
      joinCode: joinCode.trim() || 'pdfiarna',
      campType,
      pricingCategory,
      locationMode: campType === 'ski_touring' ? 'multi_location' : 'poiana_brasov',
      skiDays: generateSkiDays(startDate, Math.max(1, Math.min(14, numDays))),
      status: 'active',
      pricing: { ...season.pricing },
      lifts: [...(season.defaultLifts.length > 0 ? season.defaultLifts : POIANA_BRASOV_DEFAULT_LIFTS)],
      cashier: { openingBalance: 0, realCashCounted: null },
      instructorIds: [],
      createdAt: now,
      updatedAt: now,
    };

    await repo.createCamp(camp);
    setShowCreate(false);
    setName('');
    navigate(`/admin/camps/${camp.id}`);
  };

  return (
    <div className="page-container">
      <div
        style={{
          display: 'flex',
          alignItems: 'flex-end',
          justifyContent: 'space-between',
          gap: 16,
          flexWrap: 'wrap',
          marginBottom: 22,
        }}
      >
        <div>
          <h1 style={{ fontSize: 26, fontWeight: 800 }}>Tabere &amp; Decontări</h1>
          <p style={{ margin: '4px 0 0', color: 'var(--ink-500)' }}>
            Importă un fișier Excel gol (sau completat) din Google Drive, ori creează o tabără nouă din catalogul sezonului.
          </p>
        </div>

        <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap' }}>
          <input
            ref={fileInputRef}
            type="file"
            accept=".xlsx"
            style={{ display: 'none' }}
            onChange={handleExcelFileChange}
          />
          <button
            type="button"
            className="btn btn-secondary"
            disabled={importing}
            onClick={() => fileInputRef.current?.click()}
          >
            <Upload size={15} />
            {importing ? 'Se importă .xlsx...' : 'Importă Excel (.xlsx)'}
          </button>
          <button type="button" className="btn btn-primary" onClick={() => setShowCreate(true)}>
            <Plus size={16} />
            Tabără nouă
          </button>
        </div>
      </div>

      {importError && (
        <div
          className="card"
          style={{
            padding: '12px 16px',
            marginBottom: 18,
            background: 'var(--crimson-100)',
            color: 'var(--crimson-700)',
            borderColor: 'rgba(184,50,39,0.25)',
          }}
        >
          <strong>Eroare la import Excel:</strong> {importError}
        </div>
      )}

      <div className="camp-grid">
        {camps.map((camp) => {
          const meta = CAMP_TYPE_META[camp.campType] ?? CAMP_TYPE_META.adult_ski;
          const firstDay = camp.skiDays[0] ?? '—';
          const lastDay = camp.skiDays[camp.skiDays.length - 1] ?? '—';
          return (
            <Link key={camp.id} to={`/admin/camps/${camp.id}`} className="camp-card">
              <div
                className="camp-card-cover"
                style={{ backgroundImage: `url(${meta.image})` }}
              >
                <div style={{ display: 'flex', justifyContent: 'space-between', width: '100%', alignItems: 'flex-end', gap: 8 }}>
                  <div>
                    <span className={`badge ${meta.badgeClass}`} style={{ marginBottom: 6 }}>
                      {meta.label}
                    </span>
                    <h2 style={{ color: '#ffffff', fontSize: 18, lineHeight: 1.25 }}>{camp.name}</h2>
                  </div>
                  {camp.status === 'locked' && (
                    <span className="badge badge-amber">
                      <Lock size={11} /> Blocată
                    </span>
                  )}
                </div>
              </div>

              <div className="card-body" style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: 8, color: 'var(--ink-500)', fontSize: 13 }}>
                  <Calendar size={14} />
                  <span className="tabular">
                    {firstDay} → {lastDay} ({camp.skiDays.length} zile)
                  </span>
                </div>

                <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', fontSize: 12.5 }}>
                  <span style={{ color: 'var(--ink-500)' }}>
                    Tarif implicit:{' '}
                    <strong style={{ color: 'var(--ink-900)' }}>
                      {camp.pricingCategory === 'C'
                        ? `Copii (${camp.pricing.fixedPointPriceChild} RON/pct)`
                        : `Adulți (${camp.pricing.fixedPointPriceAdult} RON/pct)`}
                    </strong>
                  </span>
                  <span className="badge badge-spruce">Cod: {camp.joinCode}</span>
                </div>

                <div
                  style={{
                    borderTop: '1px solid var(--border-subtle)',
                    paddingTop: 10,
                    display: 'flex',
                    justifyContent: 'space-between',
                    alignItems: 'center',
                    fontSize: 12.5,
                    color: 'var(--spruce-700)',
                    fontWeight: 600,
                  }}
                >
                  <span style={{ display: 'inline-flex', alignItems: 'center', gap: 5 }}>
                    <FileSpreadsheet size={14} /> Deschide Spreadsheet &amp; Recepție
                  </span>
                  <span>→</span>
                </div>
              </div>
            </Link>
          );
        })}
      </div>

      {showCreate && (
        <div className="overlay" onClick={() => setShowCreate(false)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <div className="card-header">
              <h2 style={{ fontSize: 18 }}>Creează tabără nouă</h2>
              <button type="button" className="btn btn-ghost btn-sm" onClick={() => setShowCreate(false)}>
                ✕
              </button>
            </div>
            <form onSubmit={handleCreateCamp} className="card-body" style={{ display: 'grid', gap: 14 }}>
              <div>
                <label className="field-label" htmlFor="camp-name">
                  Nume tabără
                </label>
                <input
                  id="camp-name"
                  className="input"
                  required
                  placeholder="ex. Schi Adulți 4 — 2027"
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                />
              </div>

              <div className="two-col-grid">
                <div>
                  <label className="field-label" htmlFor="camp-type">
                    Tip tabără
                  </label>
                  <select
                    id="camp-type"
                    className="select"
                    value={campType}
                    onChange={(e) => setCampType(e.target.value as CampType)}
                  >
                    <option value="adult_ski">Schi Adulți (Poiana Brașov)</option>
                    <option value="adult_snowboard">Snowboard (Poiana Brașov)</option>
                    <option value="adult_mixed">Schi &amp; Snowboard (Poiana Brașov)</option>
                    <option value="adolescents">Adolescenți (Poiana Brașov)</option>
                    <option value="kids">Copii (cartele A instructori + C copii)</option>
                    <option value="ski_touring">Ski de Tură (Poiana + alte zone RON)</option>
                  </select>
                </div>

                <div>
                  <label className="field-label" htmlFor="camp-season">
                    Catalog Sezon (Tarife &amp; Instalații)
                  </label>
                  <select
                    id="camp-season"
                    className="select"
                    value={seasonId}
                    onChange={(e) => setSeasonId(e.target.value)}
                  >
                    {seasons.map((s) => (
                      <option key={s.id} value={s.id}>
                        {s.name}
                      </option>
                    ))}
                  </select>
                </div>
              </div>

              <div className="two-col-grid">
                <div>
                  <label className="field-label" htmlFor="camp-start">
                    Prima zi de schi
                  </label>
                  <input
                    id="camp-start"
                    type="date"
                    className="input"
                    required
                    value={startDate}
                    onChange={(e) => setStartDate(e.target.value)}
                  />
                </div>
                <div>
                  <label className="field-label" htmlFor="camp-days">
                    Număr zile de schi
                  </label>
                  <input
                    id="camp-days"
                    type="number"
                    min={1}
                    max={14}
                    className="input"
                    value={numDays}
                    onChange={(e) => setNumDays(Number(e.target.value))}
                  />
                </div>
              </div>

              <div>
                <label className="field-label" htmlFor="camp-code">
                  Cod acces instructori (Join Code)
                </label>
                <input
                  id="camp-code"
                  className="input"
                  value={joinCode}
                  onChange={(e) => setJoinCode(e.target.value)}
                />
              </div>

              <div
                style={{
                  background: 'var(--spruce-50)',
                  padding: '10px 12px',
                  borderRadius: 'var(--radius-sm)',
                  fontSize: 12.5,
                  color: 'var(--spruce-800)',
                  display: 'flex',
                  gap: 8,
                  alignItems: 'center',
                }}
              >
                <Sparkles size={15} />
                <span>
                  Tarifele (Adult/Copil) și instalațiile Poiana Brașov se clonează automat din catalogul de sezon ales.
                </span>
              </div>

              <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8, marginTop: 4 }}>
                <button type="button" className="btn btn-secondary" onClick={() => setShowCreate(false)}>
                  Anulează
                </button>
                <button type="submit" className="btn btn-primary">
                  Creează tabăra
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
