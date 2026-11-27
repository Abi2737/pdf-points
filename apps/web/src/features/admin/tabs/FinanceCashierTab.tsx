import React, { useState } from 'react';
import { Banknote, Plus, Trash2 } from 'lucide-react';
import {
  RON_DENOMINATIONS,
  sumCashDenominations,
  type CampFinancialReport,
  type CashDenominations,
  type ExpenseKind,
} from '@pdf-points/shared';
import type { CampBundle } from '../../../data/repository';
import { useAppContext } from '../../../data/repositoryContext';
import { InfoTooltip } from '../../../components/InfoTooltip';

interface FinanceCashierTabProps {
  bundle: CampBundle;
  report: CampFinancialReport;
}

export function FinanceCashierTab({ bundle, report }: FinanceCashierTabProps) {
  const { repo } = useAppContext();
  const { camp } = bundle;
  const isLocked = camp.status === 'locked' || camp.status === 'archived';

  const [showDenoms, setShowDenoms] = useState(false);
  const [kind, setKind] = useState<ExpenseKind>('other');
  const [reason, setReason] = useState('Parcare Poiana Brașov');
  const [amountRon, setAmountRon] = useState(180);
  const [driverName, setDriverName] = useState('');
  const [km, setKm] = useState(36);
  const [ratePerKm, setRatePerKm] = useState(1.5);

  const handleDenomChange = async (denom: `${(typeof RON_DENOMINATIONS)[number]}`, count: number) => {
    if (isLocked) return;
    const nextDenoms: CashDenominations = {
      ...(camp.cashier.denominations ?? {}),
      [denom]: Math.max(0, Math.floor(count || 0)),
    };
    const total = sumCashDenominations(nextDenoms);
    await repo.updateCamp(
      camp.id,
      {
        cashier: {
          ...camp.cashier,
          denominations: nextDenoms,
          realCashCounted: total,
        },
      },
      'Admin',
    );
  };

  const handleAddExpense = async (e: React.FormEvent) => {
    e.preventDefault();
    if (isLocked) return;
    const computedAmount = kind === 'private_car' ? Math.round(km * ratePerKm * 100) / 100 : Number(amountRon) || 0;
    await repo.addExpense(camp.id, {
      id: `exp-${crypto.randomUUID().slice(0, 6)}`,
      kind,
      date: camp.skiDays[camp.skiDays.length - 1] ?? new Date().toISOString().slice(0, 10),
      reason: kind === 'private_car' ? `Transport auto ${driverName}` : reason.trim() || 'Cheltuială',
      amountRon: computedAmount,
      driverName: kind === 'private_car' ? driverName.trim() : null,
      km: kind === 'private_car' ? km : null,
      ratePerKm: kind === 'private_car' ? ratePerKm : null,
    });
    setDriverName('');
  };

  const c = report.cashier;
  const mb = report.moneyBalance;
  const denoms = camp.cashier.denominations ?? {};

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 20 }}>
      <div className="two-col-grid">
        {/* Cashier Card */}
        <div className="card">
          <div className="card-header">
            <h3 style={{ fontSize: 16 }}>Casierie (Cashier)</h3>
            <InfoTooltip
              title="Formula Casierie (Cash Closing Balance)"
              formula={`${c.openingBalance} + ${c.collectedCashRon} − ${c.skiPassPaymentRon} − ${c.otherExpensesPaymentRon} = ${c.cashClosingBalance} RON`}
              lines={[
                `Încasat total participanți: ${c.collectedTotalRon} RON (din care Cash: ${c.collectedCashRon} RON, Card/Revolut: ${c.collectedNonCashRon} RON).`,
                `Plăți Card/Revolut NU intră în numerarul din casierie.`,
                `Poți folosi calculatorul de bancnote RON pentru a număra plicul și a completa automat Real Cash.`,
              ]}
            />
          </div>
          <div className="card-body" style={{ display: 'grid', gap: 10 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
              <span>Cash Opening Balance</span>
              <input
                type="number"
                className="input tabular"
                style={{ width: 120, textAlign: 'right' }}
                disabled={isLocked}
                defaultValue={c.openingBalance}
                onBlur={(e) => {
                  const val = Number(e.target.value) || 0;
                  if (val !== camp.cashier.openingBalance) {
                    void repo.updateCamp(
                      camp.id,
                      { cashier: { ...camp.cashier, openingBalance: val } },
                      'Admin',
                    );
                  }
                }}
              />
            </div>

            <div style={{ display: 'flex', justifyContent: 'space-between' }}>
              <span>Încasat Cash (Avans + Recepție Cash)</span>
              <strong className="tabular">+{c.collectedCashRon} RON</strong>
            </div>

            <div style={{ display: 'flex', justifyContent: 'space-between', color: 'var(--ink-500)', fontSize: 12.5 }}>
              <span>Încasat Card / Revolut / Transfer (informativ)</span>
              <span className="tabular">{c.collectedNonCashRon} RON</span>
            </div>

            <div style={{ display: 'flex', justifyContent: 'space-between' }}>
              <span>Ski pass payment (cartele cumpărate cash)</span>
              <strong className="tabular">−{c.skiPassPaymentRon} RON</strong>
            </div>

            <div style={{ display: 'flex', justifyContent: 'space-between' }}>
              <span>Other costs payment (parcare, transport)</span>
              <strong className="tabular">−{c.otherExpensesPaymentRon} RON</strong>
            </div>

            <div
              style={{
                borderTop: '1px solid var(--border-subtle)',
                paddingTop: 10,
                display: 'flex',
                justifyContent: 'space-between',
                fontSize: 15,
              }}
            >
              <strong>Cash Closing Balance (calculat)</strong>
              <strong className="tabular">{c.cashClosingBalance} RON</strong>
            </div>

            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 8 }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                <span>Real Cash (numărat)</span>
                <button
                  type="button"
                  className="btn btn-secondary btn-sm"
                  onClick={() => setShowDenoms((v) => !v)}
                >
                  <Banknote size={13} /> {showDenoms ? 'Ascunde bancnote' : 'Numără bancnote'}
                </button>
              </div>
              <input
                type="number"
                className="input tabular"
                style={{ width: 120, textAlign: 'right', fontWeight: 700 }}
                disabled={isLocked}
                value={c.realCashCounted ?? ''}
                placeholder="—"
                onChange={(e) => {
                  const raw = e.target.value.trim();
                  const val = raw === '' ? null : Number(raw);
                  void repo.updateCamp(
                    camp.id,
                    { cashier: { ...camp.cashier, realCashCounted: val } },
                    'Admin',
                  );
                }}
              />
            </div>

            {showDenoms && (
              <div
                style={{
                  background: 'var(--surface-canvas)',
                  border: '1px solid var(--border-subtle)',
                  borderRadius: 'var(--radius-md)',
                  padding: 12,
                  display: 'grid',
                  gridTemplateColumns: 'repeat(4, minmax(0, 1fr))',
                  gap: 8,
                }}
              >
                {RON_DENOMINATIONS.map((denom) => {
                  const key = `${denom}` as const;
                  const count = denoms[key] ?? 0;
                  return (
                    <div key={denom} style={{ background: '#ffffff', padding: '6px 8px', borderRadius: 6, border: '1px solid var(--border-subtle)' }}>
                      <div style={{ fontSize: 11.5, fontWeight: 700, color: 'var(--spruce-800)' }}>
                        {denom} RON
                      </div>
                      <input
                        type="number"
                        min={0}
                        className="input tabular"
                        style={{ padding: '4px 6px', marginTop: 3, textAlign: 'right' }}
                        disabled={isLocked}
                        value={count || ''}
                        placeholder="0"
                        onChange={(e) => void handleDenomChange(key, Number(e.target.value))}
                      />
                      <div className="tabular" style={{ fontSize: 11, color: 'var(--ink-400)', textAlign: 'right', marginTop: 2 }}>
                        = {denom * count}
                      </div>
                    </div>
                  );
                })}
              </div>
            )}

            {c.cashDifference !== null && (
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                <span>Diferență Casierie</span>
                <span
                  className={`badge tabular ${
                    c.cashDifference === 0
                      ? 'badge-emerald'
                      : c.cashDifference > 0
                        ? 'badge-sky'
                        : 'badge-crimson'
                  }`}
                >
                  {c.cashDifference > 0 ? `+${c.cashDifference}` : c.cashDifference} RON
                </span>
              </div>
            )}
          </div>
        </div>

        {/* Money Balance Card */}
        <div className="card">
          <div className="card-header">
            <h3 style={{ fontSize: 16 }}>Money Balance (Rezultat Financiar Tabără)</h3>
            <InfoTooltip
              title="Formula Money Balance"
              formula="Amount Remaining = Collected − SpentParticipantsReal − SpentInstructorsReal − Expenses + ExcessMissingValue"
              lines={[
                `Preț real Adult (redus ${camp.pricing.discountPercent}%): ${report.pricing.realPointPriceAdult.toFixed(3)} RON/pct`,
                `Preț real Copil (redus ${camp.pricing.discountPercent}%): ${report.pricing.realPointPriceChild.toFixed(3)} RON/pct`,
                ...(mb.totalDonationsRon > 0
                  ? [`Include ${mb.totalDonationsRon} RON lăsați ca donații de participanți (deja în Amount collected).`]
                  : []),
              ]}
            />
          </div>
          <div className="card-body" style={{ display: 'grid', gap: 10 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between' }}>
              <span>Amount collected (total participanți)</span>
              <strong className="tabular">{mb.amountCollectedRon.toFixed(2)} RON</strong>
            </div>
            {mb.totalDonationsRon > 0 && (
              <div style={{ display: 'flex', justifyContent: 'space-between', color: 'var(--emerald-700)', fontSize: 12.5 }}>
                <span>↳ din care Donații lăsate la Recepție</span>
                <strong className="tabular">{mb.totalDonationsRon.toFixed(2)} RON</strong>
              </div>
            )}
            <div style={{ display: 'flex', justifyContent: 'space-between' }}>
              <span>Amount spent participants (cost real cartele)</span>
              <span className="tabular">−{mb.amountSpentParticipantsRealRon.toFixed(2)} RON</span>
            </div>
            <div style={{ display: 'flex', justifyContent: 'space-between' }}>
              <span>Amount spent instructors (cost real Adult)</span>
              <span className="tabular">−{mb.amountSpentInstructorsRealRon.toFixed(2)} RON</span>
            </div>
            <div style={{ display: 'flex', justifyContent: 'space-between' }}>
              <span>Value Excess / Missing points</span>
              <span className="tabular">
                {mb.valueExcessOrMissingPointsRon >= 0 ? '+' : ''}
                {mb.valueExcessOrMissingPointsRon.toFixed(2)} RON
              </span>
            </div>
            <div style={{ display: 'flex', justifyContent: 'space-between' }}>
              <span>Other expenses + Private cars</span>
              <span className="tabular">−{mb.totalExpensesRon.toFixed(2)} RON</span>
            </div>
            <div
              style={{
                borderTop: '2px solid var(--border-strong)',
                paddingTop: 12,
                display: 'flex',
                justifyContent: 'space-between',
                alignItems: 'center',
                fontSize: 17,
              }}
            >
              <strong>Amount Remaining</strong>
              <span
                className={`badge tabular ${mb.amountRemainingRon >= 0 ? 'badge-emerald' : 'badge-crimson'}`}
                style={{ fontSize: 15, padding: '5px 12px' }}
              >
                {mb.amountRemainingRon >= 0 ? '+' : ''}
                {mb.amountRemainingRon.toFixed(2)} RON
              </span>
            </div>
          </div>
        </div>
      </div>

      {/* Expenses Table (Other Expenses & Private Cars) */}
      <div className="card">
        <div className="card-header">
          <h3 style={{ fontSize: 16 }}>Other Expenses (Parcare, Garanții) &amp; Transport Mașini Private</h3>
          <span className="badge badge-spruce tabular">Total: {mb.totalExpensesRon.toFixed(2)} RON</span>
        </div>

        <div className="sheet-wrap" style={{ border: 'none', borderRadius: 0 }}>
          <table className="sheet-table">
            <thead>
              <tr>
                <th>Categorie</th>
                <th>Dată</th>
                <th>Descriere / Șofer</th>
                <th className="num">Detaliu km</th>
                <th className="num">Sumă (RON)</th>
                <th style={{ width: 44 }} />
              </tr>
            </thead>
            <tbody>
              {bundle.expenses.map((exp) => (
                <tr key={exp.id}>
                  <td>
                    <span className={`badge ${exp.kind === 'private_car' ? 'badge-sky' : 'badge-amber'}`}>
                      {exp.kind === 'private_car' ? 'Mașină privată' : 'Alte cheltuieli'}
                    </span>
                  </td>
                  <td className="tabular">{exp.date}</td>
                  <td style={{ fontWeight: 600 }}>{exp.reason}</td>
                  <td className="num tabular" style={{ color: 'var(--ink-500)' }}>
                    {exp.kind === 'private_car' && exp.km ? `${exp.km} km × ${exp.ratePerKm} RON` : '—'}
                  </td>
                  <td className="num tabular" style={{ fontWeight: 700 }}>
                    {exp.amountRon.toFixed(2)} RON
                  </td>
                  <td>
                    {!isLocked && (
                      <button
                        type="button"
                        className="btn btn-ghost btn-sm"
                        onClick={() => repo.deleteExpense(camp.id, exp.id)}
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
            onSubmit={handleAddExpense}
            className="card-body"
            style={{ display: 'flex', gap: 8, flexWrap: 'wrap', alignItems: 'flex-end', borderTop: '1px solid var(--border-subtle)' }}
          >
            <div style={{ width: 150 }}>
              <label className="field-label">Tip cheltuială</label>
              <select className="select" value={kind} onChange={(e) => setKind(e.target.value as ExpenseKind)}>
                <option value="other">Parcare / Altele</option>
                <option value="private_car">Transport auto privat</option>
              </select>
            </div>
            {kind === 'other' ? (
              <>
                <div style={{ flex: 1, minWidth: 180 }}>
                  <label className="field-label">Descriere</label>
                  <input className="input" required value={reason} onChange={(e) => setReason(e.target.value)} />
                </div>
                <div style={{ width: 120 }}>
                  <label className="field-label">Sumă (RON)</label>
                  <input type="number" className="input tabular" value={amountRon} onChange={(e) => setAmountRon(Number(e.target.value))} />
                </div>
              </>
            ) : (
              <>
                <div style={{ flex: 1, minWidth: 160 }}>
                  <label className="field-label">Șofer</label>
                  <input className="input" required placeholder="Nume instructor" value={driverName} onChange={(e) => setDriverName(e.target.value)} />
                </div>
                <div style={{ width: 95 }}>
                  <label className="field-label">Km</label>
                  <input type="number" className="input tabular" value={km} onChange={(e) => setKm(Number(e.target.value))} />
                </div>
                <div style={{ width: 105 }}>
                  <label className="field-label">RON / km</label>
                  <input type="number" step="0.1" className="input tabular" value={ratePerKm} onChange={(e) => setRatePerKm(Number(e.target.value))} />
                </div>
              </>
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
