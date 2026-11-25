import { useMemo, useState } from 'react';
import { CheckCircle2, Search, Trash2 } from 'lucide-react';
import type { CampFinancialReport, PaymentMethod } from '@pdf-points/shared';
import type { CampBundle } from '../../../data/repository';
import { useAppContext } from '../../../data/repositoryContext';
import { InfoTooltip } from '../../../components/InfoTooltip';

interface ReceptionCheckoutTabProps {
  bundle: CampBundle;
  report: CampFinancialReport;
}

const METHODS: { value: PaymentMethod; label: string }[] = [
  { value: 'cash', label: 'Cash' },
  { value: 'card', label: 'Card' },
  { value: 'revolut', label: 'Revolut' },
  { value: 'transfer', label: 'Transfer' },
];

export function ReceptionCheckoutTab({ bundle, report }: ReceptionCheckoutTabProps) {
  const { repo } = useAppContext();
  const { camp } = bundle;
  const isLocked = camp.status === 'locked' || camp.status === 'archived';

  const [query, setQuery] = useState('');
  const [filter, setFilter] = useState<'unsettled' | 'all'>('unsettled');
  const [selectedId, setSelectedId] = useState<string>(
    report.participants.find((r) => r.participant.settlementStatus !== 'settled')?.participant.id ??
      report.participants[0]?.participant.id ??
      '',
  );
  const [method, setMethod] = useState<PaymentMethod>('cash');
  const [customAmount, setCustomAmount] = useState<string>('');
  const [note, setNote] = useState('');

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    return report.participants.filter((r) => {
      if (filter === 'unsettled' && r.participant.settlementStatus === 'settled') return false;
      if (!q) return true;
      return `${r.participant.lastName} ${r.participant.firstName} ${r.participant.currentGroupName ?? ''}`
        .toLowerCase()
        .includes(q);
    });
  }, [report.participants, query, filter]);

  const selected =
    report.participants.find((r) => r.participant.id === selectedId) ?? filtered[0] ?? null;

  const selectedPayments = useMemo(() => {
    if (!selected) return [];
    return bundle.payments.filter((p) => p.participantId === selected.participant.id);
  }, [bundle.payments, selected]);

  const totalCount = report.participants.length;
  const settledCount = report.totals.settledCount;
  const progressPct = totalCount > 0 ? Math.round((settledCount / totalCount) * 100) : 0;

  // Amount needed to bring balance to 0: if balance is -171, payment is +171; if balance is +58, refund is -58.
  const exactDelta = selected ? -selected.balanceRon : 0;
  const effectiveAmount = customAmount !== '' ? Number(customAmount) : exactDelta;

  const handleSettle = async () => {
    if (!selected || isLocked) return;
    const now = new Date().toISOString();
    const lastDay = camp.skiDays[camp.skiDays.length - 1] ?? now.slice(0, 10);

    if (effectiveAmount !== 0) {
      await repo.addPayment(
        camp.id,
        {
          id: `pay-${crypto.randomUUID().slice(0, 8)}`,
          participantId: selected.participant.id,
          day: lastDay,
          amountRon: effectiveAmount,
          kind: effectiveAmount < 0 ? 'refund' : 'checkout_settlement',
          method,
          createdByUid: 'admin',
          createdAt: now,
          note: note.trim() || (effectiveAmount < 0 ? 'Restituire recepție' : 'Decontare recepție'),
        },
        'Admin',
      );
    }

    await repo.upsertParticipant(
      camp.id,
      {
        ...selected.participant,
        settlementStatus: 'settled',
        settledAt: now,
        settledBy: 'Admin',
      },
      'Admin',
    );
    setCustomAmount('');
    setNote('');

    // Auto-select next unsettled participant for fast reception flow
    const nextUnsettled = report.participants.find(
      (r) =>
        r.participant.id !== selected.participant.id &&
        r.participant.settlementStatus !== 'settled',
    );
    if (nextUnsettled) setSelectedId(nextUnsettled.participant.id);
  };

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
      {/* Progress Banner */}
      <div className="card" style={{ padding: '14px 18px' }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 8 }}>
          <div>
            <strong style={{ fontSize: 15 }}>Progres Decontare Recepție</strong>
            <span style={{ marginLeft: 10, color: 'var(--ink-500)', fontSize: 13 }}>
              <strong className="tabular">{settledCount}</strong> / <strong className="tabular">{totalCount}</strong> participanți decontați ({progressPct}%)
            </span>
          </div>
          <span className="badge badge-spruce tabular">
            Sold rămas total: {report.totals.totalBalanceRon} RON
          </span>
        </div>
        <div style={{ height: 8, background: 'var(--surface-subtle)', borderRadius: 999, overflow: 'hidden' }}>
          <div
            style={{
              width: `${progressPct}%`,
              height: '100%',
              background: 'var(--emerald-700)',
              transition: 'width 0.25s ease',
            }}
          />
        </div>
      </div>

      <div className="checkout-layout">
        {/* Left: Searchable participant list */}
        <div className="card" style={{ overflow: 'hidden' }}>
          <div style={{ padding: 12, borderBottom: '1px solid var(--border-subtle)', display: 'grid', gap: 8 }}>
            <div style={{ position: 'relative' }}>
              <Search
                size={14}
                style={{ position: 'absolute', left: 10, top: '50%', transform: 'translateY(-50%)', color: 'var(--ink-400)' }}
              />
              <input
                className="input"
                style={{ paddingLeft: 32 }}
                placeholder="Caută rapid participant..."
                value={query}
                onChange={(e) => setQuery(e.target.value)}
              />
            </div>
            <div style={{ display: 'flex', gap: 6 }}>
              <button
                type="button"
                className={`btn btn-sm ${filter === 'unsettled' ? 'btn-primary' : 'btn-secondary'}`}
                style={{ flex: 1 }}
                onClick={() => setFilter('unsettled')}
              >
                Nedecontați ({report.totals.unsettledCount})
              </button>
              <button
                type="button"
                className={`btn btn-sm ${filter === 'all' ? 'btn-primary' : 'btn-secondary'}`}
                style={{ flex: 1 }}
                onClick={() => setFilter('all')}
              >
                Toți ({totalCount})
              </button>
            </div>
          </div>

          <div className="checkout-list">
            {filtered.map((row) => (
              <button
                key={row.participant.id}
                type="button"
                className={`checkout-person-btn ${selected?.participant.id === row.participant.id ? 'selected' : ''}`}
                onClick={() => {
                  setSelectedId(row.participant.id);
                  setCustomAmount('');
                }}
              >
                <div>
                  <div style={{ fontWeight: 600 }}>
                    {row.participant.lastName} {row.participant.firstName}
                  </div>
                  <div style={{ fontSize: 12, color: 'var(--ink-500)' }}>
                    Grupa {row.participant.currentGroupName ?? '—'} · {row.totalPoints} pct
                  </div>
                </div>
                <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                  <span
                    className={`badge tabular ${
                      row.balanceRon === 0
                        ? 'badge-spruce'
                        : row.balanceRon > 0
                          ? 'badge-emerald'
                          : 'badge-crimson'
                    }`}
                  >
                    {row.balanceRon > 0 ? `+${row.balanceRon}` : row.balanceRon} RON
                  </span>
                  {row.participant.settlementStatus === 'settled' && (
                    <CheckCircle2 size={15} color="var(--emerald-700)" />
                  )}
                </div>
              </button>
            ))}
            {filtered.length === 0 && (
              <div style={{ padding: 20, textAlign: 'center', color: 'var(--ink-500)' }}>
                Toți participanții din filtrul curent sunt decontați!
              </div>
            )}
          </div>
        </div>

        {/* Right: Active Checkout Desk Card */}
        {selected ? (
          <div className="card">
            <div className="card-header">
              <div>
                <h2 style={{ fontSize: 20 }}>
                  {selected.participant.firstName} {selected.participant.lastName}
                </h2>
                <div style={{ fontSize: 13, color: 'var(--ink-500)' }}>
                  Grupa {selected.participant.currentGroupName ?? '—'} · Tarif{' '}
                  {selected.effectiveCategory === 'C' ? 'Copil (C)' : 'Adult (A)'}
                </div>
              </div>
              {selected.participant.settlementStatus === 'settled' && (
                <span className="badge badge-emerald">
                  <CheckCircle2 size={13} /> Decontat
                </span>
              )}
            </div>

            <div className="card-body" style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
              {/* Giant Actionable Balance Banner */}
              <div
                className={`checkout-amount-banner ${
                  selected.balanceRon < 0
                    ? 'owes'
                    : selected.balanceRon > 0
                      ? 'refund'
                      : 'settled'
                }`}
              >
                <div>
                  <div style={{ fontSize: 12, fontWeight: 700, textTransform: 'uppercase', letterSpacing: '0.04em' }}>
                    {selected.balanceRon < 0
                      ? 'De încasat de la participant'
                      : selected.balanceRon > 0
                        ? 'De restituit participantului'
                        : 'Sold zero — achitat integral'}
                  </div>
                  <div className="tabular" style={{ fontSize: 34, fontWeight: 800, fontFamily: 'var(--font-display)' }}>
                    {Math.abs(selected.balanceRon)} RON
                  </div>
                </div>

                <InfoTooltip
                  title="Explicație completă decontare"
                  formula={`(${selected.depositRon} avans + ${selected.additionalPaymentsRon} plăți) − ${selected.totalRon} total = ${selected.balanceRon} RON`}
                  lines={[
                    `Total puncte: ${selected.totalPoints} pct → ${selected.pointsCostRon} RON`,
                    ...(selected.directCostRon > 0 ? [`Ski de Tură prin tabără: +${selected.directCostRon} RON`] : []),
                    ...(selected.paidDirectlyRon > 0 ? [`Ski de Tură plătit direct: ${selected.paidDirectlyRon} RON (exclus)`] : []),
                    `Avans inițial: ${selected.depositRon} RON`,
                    `Plăți/restituiri anterioare: ${selected.additionalPaymentsRon} RON`,
                  ]}
                />
              </div>

              {/* Quick numeric summary */}
              <div className="kpi-grid">
                <div className="kpi-box">
                  <div className="kpi-label">Puncte consumate</div>
                  <div className="kpi-value tabular">{selected.totalPoints} pct</div>
                </div>
                <div className="kpi-box">
                  <div className="kpi-label">Total de plată</div>
                  <div className="kpi-value tabular">{selected.totalRon} RON</div>
                </div>
                <div className="kpi-box">
                  <div className="kpi-label">Total achitat până acum</div>
                  <div className="kpi-value tabular">{selected.totalPaidRon} RON</div>
                </div>
              </div>

              {/* Settlement Form */}
              {!isLocked && (
                <div
                  style={{
                    border: '1px solid var(--border-subtle)',
                    borderRadius: 'var(--radius-md)',
                    padding: 16,
                    background: 'var(--surface-canvas)',
                    display: 'grid',
                    gap: 12,
                  }}
                >
                  <div>
                    <span className="field-label">Metodă de plată / restituire</span>
                    <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                      {METHODS.map((m) => (
                        <button
                          key={m.value}
                          type="button"
                          className={`btn btn-sm ${method === m.value ? 'btn-primary' : 'btn-secondary'}`}
                          onClick={() => setMethod(m.value)}
                        >
                          {m.label}
                        </button>
                      ))}
                    </div>
                  </div>

                  <div className="two-col-grid">
                    <div>
                      <label className="field-label">
                        Sumă tranzacție (+ încasat / − restituit)
                      </label>
                      <input
                        type="number"
                        className="input tabular"
                        value={customAmount !== '' ? customAmount : exactDelta}
                        onChange={(e) => setCustomAmount(e.target.value)}
                      />
                    </div>
                    <div>
                      <label className="field-label">Notiță (opțional)</label>
                      <input
                        className="input"
                        placeholder="ex. Achitat Revolut"
                        value={note}
                        onChange={(e) => setNote(e.target.value)}
                      />
                    </div>
                  </div>

                  <button type="button" className="btn btn-success btn-lg" onClick={handleSettle}>
                    <CheckCircle2 size={18} />
                    Confirmă ({effectiveAmount > 0 ? `+${effectiveAmount}` : effectiveAmount} RON · {method}) &amp; Marchează Decontat
                  </button>
                </div>
              )}

              {/* Payment History */}
              {selectedPayments.length > 0 && (
                <div>
                  <h4 style={{ fontSize: 13.5, marginBottom: 8 }}>Istoric plăți / restituiri</h4>
                  <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
                    {selectedPayments.map((pay) => (
                      <div
                        key={pay.id}
                        style={{
                          display: 'flex',
                          justifyContent: 'space-between',
                          alignItems: 'center',
                          padding: '8px 12px',
                          background: 'var(--surface-subtle)',
                          borderRadius: 'var(--radius-sm)',
                        }}
                      >
                        <div>
                          <strong className="tabular">
                            {pay.amountRon > 0 ? `+${pay.amountRon}` : pay.amountRon} RON
                          </strong>{' '}
                          <span className="badge badge-spruce">{pay.method}</span>
                          {pay.note && (
                            <span style={{ marginLeft: 8, fontSize: 12, color: 'var(--ink-500)' }}>
                              {pay.note}
                            </span>
                          )}
                        </div>
                        {!isLocked && (
                          <button
                            type="button"
                            className="btn btn-ghost btn-sm"
                            title="Șterge plata"
                            onClick={() => repo.deletePayment(camp.id, pay.id, 'Admin')}
                          >
                            <Trash2 size={13} />
                          </button>
                        )}
                      </div>
                    ))}
                  </div>
                </div>
              )}
            </div>
          </div>
        ) : (
          <div className="card card-body">Selectează un participant din listă.</div>
        )}
      </div>
    </div>
  );
}
