import { useEffect, useState } from 'react';
import { Save } from 'lucide-react';
import { DEFAULT_SEASON_CATALOG, resolvePricing } from '@pdf-points/shared';
import type { SeasonCatalog } from '@pdf-points/shared';
import { useAppContext } from '../../data/repositoryContext';
import { InfoTooltip } from '../../components/InfoTooltip';

export function SeasonCatalogPage() {
  const { repo, version } = useAppContext();
  const [season, setSeason] = useState<SeasonCatalog>(DEFAULT_SEASON_CATALOG);
  const [savedNotice, setSavedNotice] = useState(false);

  useEffect(() => {
    void (async () => {
      const list = await repo.listSeasons();
      if (list.length > 0) setSeason(list[0]);
    })();
  }, [repo, version]);

  const resolved = resolvePricing(season.pricing);

  const handleSave = async () => {
    await repo.saveSeason(season);
    setSavedNotice(true);
    setTimeout(() => setSavedNotice(false), 2500);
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
          marginBottom: 20,
        }}
      >
        <div>
          <h1 style={{ fontSize: 24, fontWeight: 800 }}>Catalog Reutilizabil de Sezon</h1>
          <p style={{ margin: '4px 0 0', color: 'var(--ink-500)' }}>
            Configurează o singură dată tarifele de cartele și punctele instalațiilor Poiana Brașov — fiecare tabără nouă le moștenește automat.
          </p>
        </div>
        <button type="button" className="btn btn-primary" onClick={handleSave}>
          <Save size={15} />
          {savedNotice ? 'Salvat ✓' : 'Salvează catalogul'}
        </button>
      </div>

      <div className="two-col-grid">
        <div className="card">
          <div className="card-header">
            <h2 style={{ fontSize: 16 }}>Tarife Cartele &amp; Puncte (Adult / Copil)</h2>
            <InfoTooltip
              title="Cum se calculează prețul real per punct"
              formula={`Preț redus = Preț oficial × (1 - ${season.pricing.discountPercent}%)`}
              lines={[
                `Adult: ${season.pricing.officialCardPriceAdult} × ${(1 - season.pricing.discountPercent / 100).toFixed(2)} = ${resolved.discountedCardPriceAdult.toFixed(2)} RON ÷ ${season.pricing.officialCardPointsAdult} pct = ${resolved.realPointPriceAdult.toFixed(3)} RON/pct`,
                `Copil: ${season.pricing.officialCardPriceChild} × ${(1 - season.pricing.discountPercent / 100).toFixed(2)} = ${resolved.discountedCardPriceChild.toFixed(2)} RON ÷ ${season.pricing.officialCardPointsChild} pct = ${resolved.realPointPriceChild.toFixed(3)} RON/pct`,
                'Prețul fix (ex. 4.2 / 2.6) este cel facturat participanților și acoperă și punctele instructorilor + parcare/transport.',
              ]}
            />
          </div>
          <div className="card-body" style={{ display: 'grid', gap: 12 }}>
            <div>
              <label className="field-label">Nume sezon</label>
              <input
                className="input"
                value={season.name}
                onChange={(e) => setSeason({ ...season, name: e.target.value })}
              />
            </div>

            <div className="two-col-grid">
              <div>
                <label className="field-label">Preț fix facturat Adult (RON/pct)</label>
                <input
                  type="number"
                  step="0.1"
                  className="input tabular"
                  value={season.pricing.fixedPointPriceAdult}
                  onChange={(e) =>
                    setSeason({
                      ...season,
                      pricing: { ...season.pricing, fixedPointPriceAdult: Number(e.target.value) },
                    })
                  }
                />
              </div>
              <div>
                <label className="field-label">Preț fix facturat Copil (RON/pct)</label>
                <input
                  type="number"
                  step="0.1"
                  className="input tabular"
                  value={season.pricing.fixedPointPriceChild}
                  onChange={(e) =>
                    setSeason({
                      ...season,
                      pricing: { ...season.pricing, fixedPointPriceChild: Number(e.target.value) },
                    })
                  }
                />
              </div>
            </div>

            <div className="two-col-grid">
              <div>
                <label className="field-label">Cartelă oficială Adult (RON / 240p)</label>
                <input
                  type="number"
                  className="input tabular"
                  value={season.pricing.officialCardPriceAdult}
                  onChange={(e) =>
                    setSeason({
                      ...season,
                      pricing: { ...season.pricing, officialCardPriceAdult: Number(e.target.value) },
                    })
                  }
                />
              </div>
              <div>
                <label className="field-label">Cartelă oficială Copil (RON / 240p)</label>
                <input
                  type="number"
                  className="input tabular"
                  value={season.pricing.officialCardPriceChild}
                  onChange={(e) =>
                    setSeason({
                      ...season,
                      pricing: { ...season.pricing, officialCardPriceChild: Number(e.target.value) },
                    })
                  }
                />
              </div>
            </div>

            <div className="two-col-grid">
              <div>
                <label className="field-label">Discount grup / partener (%)</label>
                <input
                  type="number"
                  className="input tabular"
                  value={season.pricing.discountPercent}
                  onChange={(e) =>
                    setSeason({
                      ...season,
                      pricing: { ...season.pricing, discountPercent: Number(e.target.value) },
                    })
                  }
                />
              </div>
              <div>
                <label className="field-label">Tarif transport auto privat (RON/km)</label>
                <input
                  type="number"
                  step="0.1"
                  className="input tabular"
                  value={season.defaultCarRatePerKm}
                  onChange={(e) =>
                    setSeason({ ...season, defaultCarRatePerKm: Number(e.target.value) })
                  }
                />
              </div>
            </div>

            <div
              style={{
                background: 'var(--surface-subtle)',
                padding: '10px 12px',
                borderRadius: 'var(--radius-sm)',
                fontSize: 12.5,
                display: 'flex',
                justifyContent: 'space-between',
                flexWrap: 'wrap',
                gap: 8,
              }}
            >
              <span>
                Real Adult:{' '}
                <strong className="tabular">{resolved.realPointPriceAdult.toFixed(3)} RON/pct</strong> (
                {resolved.discountedCardPriceAdult} RON/cartelă)
              </span>
              <span>
                Real Copil:{' '}
                <strong className="tabular">{resolved.realPointPriceChild.toFixed(3)} RON/pct</strong> (
                {resolved.discountedCardPriceChild} RON/cartelă)
              </span>
            </div>
          </div>
        </div>

        <div className="card">
          <div className="card-header">
            <h2 style={{ fontSize: 16 }}>Instalații Poiana Brașov (Puncte implicite)</h2>
          </div>
          <div className="card-body" style={{ padding: 0 }}>
            <table className="sheet-table">
              <thead>
                <tr>
                  <th>Instalație</th>
                  <th>Tip</th>
                  <th className="num">Puncte</th>
                </tr>
              </thead>
              <tbody>
                {season.defaultLifts.map((lift, idx) => (
                  <tr key={lift.id}>
                    <td style={{ fontWeight: 600 }}>{lift.name}</td>
                    <td style={{ color: 'var(--ink-500)', textTransform: 'capitalize' }}>
                      {lift.type.replace('_', ' ')}
                    </td>
                    <td className="num" style={{ width: 95 }}>
                      <input
                        type="number"
                        min={1}
                        max={20}
                        className="input-inline tabular"
                        style={{ textAlign: 'right', fontWeight: 700 }}
                        value={lift.defaultPoints}
                        onChange={(e) => {
                          const next = [...season.defaultLifts];
                          next[idx] = { ...lift, defaultPoints: Number(e.target.value) };
                          setSeason({ ...season, defaultLifts: next });
                        }}
                      />
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      </div>
    </div>
  );
}
