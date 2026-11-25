import React, { useState } from 'react';
import { Plus, Trash2 } from 'lucide-react';
import type {
  CampFinancialReport,
  CardTransactionKind,
  PricingCategory,
  SkiCard,
} from '@pdf-points/shared';
import type { CampBundle } from '../../../data/repository';
import { useAppContext } from '../../../data/repositoryContext';
import { InfoTooltip } from '../../../components/InfoTooltip';

interface CardsControlTabProps {
  bundle: CampBundle;
  report: CampFinancialReport;
}

export function CardsControlTab({ bundle, report }: CardsControlTabProps) {
  const { repo } = useAppContext();
  const { camp } = bundle;
  const isLocked = camp.status === 'locked' || camp.status === 'archived';

  // Add physical card state
  const [serial, setSerial] = useState('');
  const [cardType, setCardType] = useState<PricingCategory>('A');
  const [owner, setOwner] = useState('');
  const [beforePts, setBeforePts] = useState(0);
  const [loadedPts, setLoadedPts] = useState(240);

  // Add card transaction state
  const [txKind, setTxKind] = useState<CardTransactionKind>('introduced');
  const [txType, setTxType] = useState<PricingCategory>('A');
  const [txCount, setTxCount] = useState(1);
  const [txPtsPerCard, setTxPtsPerCard] = useState(240);
  const [txCostRon, setTxCostRon] = useState(0);

  const handleAddCard = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!serial.trim() || isLocked) return;
    const instructor = bundle.participants.find(
      (p) => p.isInstructor && `${p.firstName} ${p.lastName}`.toLowerCase().includes(owner.trim().toLowerCase()),
    );
    const card: SkiCard = {
      id: `card-${crypto.randomUUID().slice(0, 6)}`,
      serialNumber: serial.trim(),
      cardType,
      assignedInstructorUid: instructor?.linkedUserId ?? instructor?.id ?? null,
      assignedInstructorName: owner.trim() || null,
      pointsBeforeCamp: Number(beforePts) || 0,
      pointsLoadedInCamp: Number(loadedPts) || 0,
      pointsAfterCampReal: null,
      status: 'active',
    };
    await repo.upsertCard(camp.id, card, 'Admin');
    setSerial('');
    setOwner('');
  };

  const handleAddTx = async (e: React.FormEvent) => {
    e.preventDefault();
    if (isLocked) return;
    await repo.addCardTransaction(camp.id, {
      id: `tx-${crypto.randomUUID().slice(0, 6)}`,
      kind: txKind,
      cardType: txType,
      date: camp.skiDays[0] ?? new Date().toISOString().slice(0, 10),
      cardCount: Number(txCount) || 1,
      pointsPerCard: Number(txPtsPerCard) || 240,
      totalPoints: (Number(txCount) || 1) * (Number(txPtsPerCard) || 240),
      costRon: txKind === 'bought' ? Number(txCostRon) || 0 : 0,
    });
    setTxCostRon(0);
  };

  const pcA = report.pointsControl.adult;
  const pcC = report.pointsControl.child;

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 20 }}>
      {/* Points Control Summary Cards (Adult & Child) */}
      <div className="two-col-grid">
        {[
          {
            label: 'Points Control — Adulți (A) + Instructori',
            data: pcA,
            realRate: report.pricing.realPointPriceAdult,
            note: 'Include întotdeauna punctele tuturor instructorilor (chiar și în tabăra de copii).',
          },
          {
            label: 'Points Control — Copii (C)',
            data: pcC,
            realRate: report.pricing.realPointPriceChild,
            note: 'Puncte consumate de participanții cu tarif/cartele de Copil (C).',
          },
        ].map(({ label, data, realRate, note }) => {
          const valRon = data.excessOrMissingPoints * realRate;
          return (
            <div key={label} className="card">
              <div className="card-header">
                <h3 style={{ fontSize: 15 }}>{label}</h3>
                <InfoTooltip
                  title={label}
                  formula={`Rest calculat = ${data.pointsBeforeCamp} + ${data.pointsAddedTotal} − ${data.pointsUsed} = ${data.calculatedRestPoints} pct`}
                  lines={[
                    `Puncte la început (before camp): ${data.pointsBeforeCamp}`,
                    `Cumpărate + Introduse din stoc: +${data.pointsAddedTotal}`,
                    `Puncte consumate: −${data.pointsUsed}`,
                    `Puncte reale pe cartele (after camp): ${data.realPointsOnCards}`,
                    `Diferență (Excess/Missing): ${data.realPointsOnCards} − ${data.calculatedRestPoints} = ${data.excessOrMissingPoints} pct (${valRon.toFixed(2)} RON la ${realRate.toFixed(3)} RON/pct)`,
                    note,
                  ]}
                />
              </div>
              <div className="card-body" style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 12 }}>
                <div>
                  <div style={{ fontSize: 11.5, color: 'var(--ink-500)' }}>Început + Adăugate</div>
                  <div className="tabular" style={{ fontWeight: 700, fontSize: 16 }}>
                    {data.pointsBeforeCamp} + {data.pointsAddedTotal}
                  </div>
                </div>
                <div>
                  <div style={{ fontSize: 11.5, color: 'var(--ink-500)' }}>Consumate / Rest calc.</div>
                  <div className="tabular" style={{ fontWeight: 700, fontSize: 16 }}>
                    {data.pointsUsed} / {data.calculatedRestPoints}
                  </div>
                </div>
                <div>
                  <div style={{ fontSize: 11.5, color: 'var(--ink-500)' }}>Real pe cartele / Diff</div>
                  <div className="tabular" style={{ fontWeight: 700, fontSize: 16, display: 'flex', alignItems: 'center', gap: 6 }}>
                    <span>{data.realPointsOnCards}</span>
                    <span
                      className={`badge ${
                        data.excessOrMissingPoints === 0
                          ? 'badge-spruce'
                          : data.excessOrMissingPoints > 0
                            ? 'badge-emerald'
                            : 'badge-crimson'
                      }`}
                    >
                      {data.excessOrMissingPoints > 0
                        ? `+${data.excessOrMissingPoints}`
                        : data.excessOrMissingPoints}{' '}
                      pct
                    </span>
                  </div>
                </div>
              </div>
            </div>
          );
        })}
      </div>

      {/* Physical Cards Inventory (Serial Nr. + Live Estimat + After Real) */}
      <div className="card">
        <div className="card-header">
          <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
            <h3 style={{ fontSize: 16 }}>Inventar Cartele Fizice (Serial Nr. &amp; Reconciliere per Instructor)</h3>
            <InfoTooltip
              title="Reconciliere per cartelă fizică"
              formula="Estimat rămas = Before + Loaded − Urcări înregistrate pe cartelă"
              lines={[
                'Instructorii văd soldul estimat live în PWA / aplicația mobilă (fără tap-uri extra).',
                'Seara sau la finalul taberei introduci valoarea citită la turnichet în coloana „After real” și vezi imediat pe ce cartelă lipsesc sau sunt puncte în plus.',
              ]}
            />
          </div>
        </div>

        <div className="sheet-wrap" style={{ border: 'none', borderRadius: 0 }}>
          <table className="sheet-table">
            <thead>
              <tr>
                <th>Tip</th>
                <th>Serial Nr.</th>
                <th>Instructor</th>
                <th className="num">Before</th>
                <th className="num">Loaded</th>
                <th className="num">Scăzute live</th>
                <th className="num">Estimat rest</th>
                <th className="num" style={{ width: 110 }}>After real</th>
                <th className="num">Diff</th>
                <th style={{ width: 44 }} />
              </tr>
            </thead>
            <tbody>
              {report.cardReconciliations.map((cr) => (
                <tr key={cr.card.id}>
                  <td>
                    <span className={`badge ${cr.card.cardType === 'C' ? 'badge-emerald' : 'badge-spruce'}`}>
                      {cr.card.cardType}
                    </span>
                  </td>
                  <td className="tabular" style={{ fontWeight: 700 }}>
                    {cr.card.serialNumber}
                  </td>
                  <td>{cr.card.assignedInstructorName ?? '—'}</td>
                  <td className="num tabular">{cr.card.pointsBeforeCamp}</td>
                  <td className="num tabular">{cr.card.pointsLoadedInCamp}</td>
                  <td className="num tabular">{cr.pointsUsedTracked}</td>
                  <td className="num tabular" style={{ fontWeight: 600 }}>
                    {cr.estimatedRemaining}
                  </td>
                  <td className="num">
                    <input
                      type="number"
                      className="input-inline tabular"
                      style={{ textAlign: 'right', fontWeight: 700 }}
                      disabled={isLocked}
                      defaultValue={cr.card.pointsAfterCampReal ?? ''}
                      placeholder="—"
                      onBlur={(e) => {
                        const raw = e.target.value.trim();
                        const nextVal = raw === '' ? null : Number(raw);
                        if (nextVal !== cr.card.pointsAfterCampReal) {
                          void repo.upsertCard(
                            camp.id,
                            { ...cr.card, pointsAfterCampReal: nextVal },
                            'Admin',
                          );
                        }
                      }}
                    />
                  </td>
                  <td className="num tabular">
                    {cr.differenceVsReal === null ? (
                      '—'
                    ) : (
                      <span
                        className={`badge ${
                          cr.differenceVsReal === 0
                            ? 'badge-spruce'
                            : cr.differenceVsReal > 0
                              ? 'badge-emerald'
                              : 'badge-crimson'
                        }`}
                      >
                        {cr.differenceVsReal > 0 ? `+${cr.differenceVsReal}` : cr.differenceVsReal}
                      </span>
                    )}
                  </td>
                  <td>
                    {!isLocked && (
                      <button
                        type="button"
                        className="btn btn-ghost btn-sm"
                        onClick={() => repo.deleteCard(camp.id, cr.card.id)}
                      >
                        <Trash2 size={13} />
                      </button>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>

        {!isLocked && (
          <form
            onSubmit={handleAddCard}
            className="card-body"
            style={{ display: 'flex', gap: 8, flexWrap: 'wrap', alignItems: 'flex-end', borderTop: '1px solid var(--border-subtle)' }}
          >
            <div style={{ width: 85 }}>
              <label className="field-label">Tip</label>
              <select
                className="select"
                value={cardType}
                onChange={(e) => setCardType(e.target.value as PricingCategory)}
              >
                <option value="A">Adult (A)</option>
                <option value="C">Copil (C)</option>
              </select>
            </div>
            <div style={{ width: 130 }}>
              <label className="field-label">Serial Nr.</label>
              <input className="input" required placeholder="1640-1" value={serial} onChange={(e) => setSerial(e.target.value)} />
            </div>
            <div style={{ flex: 1, minWidth: 150 }}>
              <label className="field-label">Instructor alocat</label>
              <input className="input" placeholder="ex. Alex Munteanu" value={owner} onChange={(e) => setOwner(e.target.value)} />
            </div>
            <div style={{ width: 95 }}>
              <label className="field-label">Before pct</label>
              <input type="number" className="input tabular" value={beforePts} onChange={(e) => setBeforePts(Number(e.target.value))} />
            </div>
            <div style={{ width: 95 }}>
              <label className="field-label">Loaded pct</label>
              <input type="number" className="input tabular" value={loadedPts} onChange={(e) => setLoadedPts(Number(e.target.value))} />
            </div>
            <button type="submit" className="btn btn-primary">
              <Plus size={14} /> Adaugă cartelă
            </button>
          </form>
        )}
      </div>

      {/* Cards Bought & Cards Introduced */}
      <div className="card">
        <div className="card-header">
          <h3 style={{ fontSize: 16 }}>Cartele Cumpărate (Bought) &amp; Introduse din Stoc (Introduced)</h3>
        </div>
        <div className="sheet-wrap" style={{ border: 'none', borderRadius: 0 }}>
          <table className="sheet-table">
            <thead>
              <tr>
                <th>Operațiune</th>
                <th>Tip</th>
                <th>Dată</th>
                <th className="num">Nr. cartele</th>
                <th className="num">Puncte / cartelă</th>
                <th className="num">Total Puncte</th>
                <th className="num">Cost (RON)</th>
                <th style={{ width: 44 }} />
              </tr>
            </thead>
            <tbody>
              {bundle.cardTransactions.map((tx) => (
                <tr key={tx.id}>
                  <td>
                    <span className={`badge ${tx.kind === 'bought' ? 'badge-amber' : 'badge-sky'}`}>
                      {tx.kind === 'bought' ? 'Cumpărată' : 'Introdusă stoc'}
                    </span>
                  </td>
                  <td>{tx.cardType}</td>
                  <td className="tabular">{tx.date}</td>
                  <td className="num tabular">{tx.cardCount}</td>
                  <td className="num tabular">{tx.pointsPerCard}</td>
                  <td className="num tabular" style={{ fontWeight: 700 }}>
                    {tx.totalPoints}
                  </td>
                  <td className="num tabular">{tx.costRon} RON</td>
                  <td>
                    {!isLocked && (
                      <button
                        type="button"
                        className="btn btn-ghost btn-sm"
                        onClick={() => repo.deleteCardTransaction(camp.id, tx.id)}
                      >
                        <Trash2 size={13} />
                      </button>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>

        {!isLocked && (
          <form
            onSubmit={handleAddTx}
            className="card-body"
            style={{ display: 'flex', gap: 8, flexWrap: 'wrap', alignItems: 'flex-end', borderTop: '1px solid var(--border-subtle)' }}
          >
            <div style={{ width: 140 }}>
              <label className="field-label">Operațiune</label>
              <select className="select" value={txKind} onChange={(e) => setTxKind(e.target.value as CardTransactionKind)}>
                <option value="introduced">Introdusă stoc</option>
                <option value="bought">Cumpărată (cash)</option>
              </select>
            </div>
            <div style={{ width: 90 }}>
              <label className="field-label">Tip</label>
              <select className="select" value={txType} onChange={(e) => setTxType(e.target.value as PricingCategory)}>
                <option value="A">Adult (A)</option>
                <option value="C">Copil (C)</option>
              </select>
            </div>
            <div style={{ width: 95 }}>
              <label className="field-label">Nr. cartele</label>
              <input type="number" min={1} className="input tabular" value={txCount} onChange={(e) => setTxCount(Number(e.target.value))} />
            </div>
            <div style={{ width: 110 }}>
              <label className="field-label">Pct / cartelă</label>
              <input type="number" className="input tabular" value={txPtsPerCard} onChange={(e) => setTxPtsPerCard(Number(e.target.value))} />
            </div>
            {txKind === 'bought' && (
              <div style={{ width: 120 }}>
                <label className="field-label">Cost total RON</label>
                <input type="number" className="input tabular" value={txCostRon} onChange={(e) => setTxCostRon(Number(e.target.value))} />
              </div>
            )}
            <button type="submit" className="btn btn-primary">
              <Plus size={14} /> Adaugă
            </button>
          </form>
        )}
      </div>
    </div>
  );
}
