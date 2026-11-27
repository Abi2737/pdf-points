import React, { useMemo, useState } from 'react';
import {
  AlertTriangle,
  Plus,
  Search,
  Trash2,
  UserPlus,
} from 'lucide-react';
import {
  findDuplicateLiftEvents,
  POIANA_BRASOV_LOCATION_NAME,
} from '@pdf-points/shared';
import type {
  CampFinancialReport,
  LiftEvent,
  Participant,
  PricingTier,
} from '@pdf-points/shared';
import type { CampBundle } from '../../../data/repository';
import { useAppContext } from '../../../data/repositoryContext';
import { InfoTooltip } from '../../../components/InfoTooltip';

const TIER_LABELS: Record<PricingTier, string> = {
  fixed_adult: 'A fix',
  fixed_child: 'C fix',
  real_adult: 'A real',
  real_child: 'C real',
};

interface SpreadsheetTabProps {
  bundle: CampBundle;
  report: CampFinancialReport;
}

export function SpreadsheetTab({ bundle, report }: SpreadsheetTabProps) {
  const { repo } = useAppContext();
  const { camp } = bundle;
  const isLocked = camp.status === 'locked' || camp.status === 'archived';

  const [search, setSearch] = useState('');
  const [groupFilter, setGroupFilter] = useState('ALL');
  const [onlyUnsettled, setOnlyUnsettled] = useState(false);

  // Add person modal
  const [addingRole, setAddingRole] = useState<'participant' | 'instructor' | null>(null);
  const [newFirst, setNewFirst] = useState('');
  const [newLast, setNewLast] = useState('');
  const [newGroup, setNewGroup] = useState('');
  const [newDeposit, setNewDeposit] = useState(200);
  const [newEmail, setNewEmail] = useState('');

  // Lift Details Drawer (clicking a daily points cell)
  const [drawerTarget, setDrawerTarget] = useState<{
    person: Participant;
    day: string;
  } | null>(null);
  const [manualLiftId, setManualLiftId] = useState(camp.lifts[0]?.id ?? 'custom-pts');
  const [manualCustomPts, setManualCustomPts] = useState(6);
  const [manualDirectRon, setManualDirectRon] = useState(80);
  const [manualDirectName, setManualDirectName] = useState('Telegondola Sinaia');
  const [manualDirectLocation, setManualDirectLocation] = useState('Sinaia');
  const [manualPaidDirectly, setManualPaidDirectly] = useState(false);
  const [manualMode, setManualMode] = useState<'points' | 'direct_ron'>('points');

  const duplicates = useMemo(() => findDuplicateLiftEvents(bundle.liftEvents), [bundle.liftEvents]);
  const duplicateEventIds = useMemo(() => {
    const s = new Set<string>();
    for (const d of duplicates) {
      s.add(d.originalEventId);
      s.add(d.duplicateEventId);
    }
    return s;
  }, [duplicates]);

  const cellHasDup = useMemo(() => {
    const map = new Set<string>();
    for (const ev of bundle.liftEvents) {
      if (!ev.deleted && duplicateEventIds.has(ev.id)) {
        map.add(`${ev.personId}::${ev.day}`);
      }
    }
    return map;
  }, [bundle.liftEvents, duplicateEventIds]);

  const allGroups = useMemo(() => {
    const set = new Set<string>();
    for (const p of report.participants) {
      if (p.participant.currentGroupName) set.add(p.participant.currentGroupName);
    }
    return Array.from(set).sort();
  }, [report.participants]);

  const filteredParticipants = useMemo(() => {
    const q = search.trim().toLowerCase();
    return report.participants.filter((row) => {
      if (groupFilter !== 'ALL' && (row.participant.currentGroupName ?? '') !== groupFilter) {
        return false;
      }
      if (onlyUnsettled && row.participant.settlementStatus === 'settled') {
        return false;
      }
      if (!q) return true;
      const full = `${row.participant.lastName} ${row.participant.firstName} ${row.participant.currentGroupName ?? ''} ${row.participant.email ?? ''}`.toLowerCase();
      return full.includes(q);
    });
  }, [report.participants, search, groupFilter, onlyUnsettled]);

  const handleTierChange = async (p: Participant, nextTier: PricingTier) => {
    if (isLocked) return;
    const defaultTier: PricingTier = camp.pricingCategory === 'C' ? 'fixed_child' : 'fixed_adult';
    const nextCat = nextTier === 'fixed_child' || nextTier === 'real_child' ? 'C' : 'A';
    await repo.upsertParticipant(
      camp.id,
      {
        ...p,
        pricingTierOverride: nextTier === defaultTier ? null : nextTier,
        pricingCategoryOverride: nextCat === camp.pricingCategory ? null : nextCat,
      },
      'Admin',
    );
  };

  const handleInlineField = async (p: Participant, patch: Partial<Participant>) => {
    if (isLocked) return;
    await repo.upsertParticipant(camp.id, { ...p, ...patch }, 'Admin');
  };

  const handleAddPerson = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!addingRole || (!newFirst.trim() && !newLast.trim())) return;
    const isInstr = addingRole === 'instructor';
    const nextOrder = isInstr
      ? 1000 + report.instructors.length + 1
      : report.participants.length + 1;
    const person: Participant = {
      id: `${isInstr ? 'instr' : 'p'}-${crypto.randomUUID().slice(0, 6)}`,
      sortOrder: nextOrder,
      firstName: newFirst.trim(),
      lastName: newLast.trim(),
      email: newEmail.trim() || null,
      currentGroupName: isInstr ? null : newGroup.trim() || null,
      isInstructor: isInstr,
      deposit: isInstr ? 0 : Number(newDeposit) || 0,
      settlementStatus: isInstr ? 'settled' : 'unsettled',
    };
    await repo.upsertParticipant(camp.id, person, 'Admin');
    setAddingRole(null);
    setNewFirst('');
    setNewLast('');
    setNewGroup('');
    setNewEmail('');
  };

  const drawerEvents = useMemo(() => {
    if (!drawerTarget) return [];
    return bundle.liftEvents
      .filter(
        (e) =>
          !e.deleted &&
          e.personId === drawerTarget.person.id &&
          e.day === drawerTarget.day,
      )
      .sort((a, b) => a.timestamp.localeCompare(b.timestamp));
  }, [bundle.liftEvents, drawerTarget]);

  const handleAddManualLift = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!drawerTarget || isLocked) return;
    const now = new Date().toISOString();
    const chosenLift = camp.lifts.find((l) => l.id === manualLiftId);

    const ev: LiftEvent =
      manualMode === 'points'
        ? {
            id: `ev-${crypto.randomUUID().slice(0, 8)}`,
            day: drawerTarget.day,
            timestamp: `${drawerTarget.day}T12:00:00.000Z`,
            personId: drawerTarget.person.id,
            personIsInstructor: drawerTarget.person.isInstructor,
            recordedByUid: 'admin',
            isGuestLift: false,
            pricingMode: 'points',
            liftId: chosenLift ? chosenLift.id : 'manual-adjustment',
            liftName: chosenLift ? chosenLift.name : 'Ajustare manuală puncte',
            liftType: chosenLift ? chosenLift.type : 'other',
            locationName: chosenLift ? chosenLift.locationName : POIANA_BRASOV_LOCATION_NAME,
            points: chosenLift ? chosenLift.defaultPoints : Number(manualCustomPts) || 0,
            directCostRon: 0,
            paidDirectlyByParticipant: false,
            cardType: drawerTarget.person.isInstructor
              ? 'A'
              : (drawerTarget.person.pricingCategoryOverride ?? camp.pricingCategory),
            source: 'web_admin_manual',
            createdAt: now,
          }
        : {
            id: `ev-${crypto.randomUUID().slice(0, 8)}`,
            day: drawerTarget.day,
            timestamp: `${drawerTarget.day}T12:00:00.000Z`,
            personId: drawerTarget.person.id,
            personIsInstructor: drawerTarget.person.isInstructor,
            recordedByUid: 'admin',
            isGuestLift: false,
            pricingMode: 'direct_ron',
            liftId: `custom-${Date.now()}`,
            liftName: manualDirectName.trim() || 'Urcare externă',
            liftType: 'other',
            locationName: manualDirectLocation.trim() || 'Alte zone',
            points: 0,
            directCostRon: Number(manualDirectRon) || 0,
            paidDirectlyByParticipant: manualPaidDirectly,
            source: 'web_admin_manual',
            createdAt: now,
          };

    await repo.addLiftEvents(camp.id, [ev], 'Admin');
  };

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
      {/* Toolbar */}
      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          gap: 12,
          flexWrap: 'wrap',
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, flexWrap: 'wrap', flex: 1 }}>
          <div style={{ position: 'relative', minWidth: 220, maxWidth: 320, flex: 1 }}>
            <Search
              size={14}
              style={{ position: 'absolute', left: 10, top: '50%', transform: 'translateY(-50%)', color: 'var(--ink-400)' }}
            />
            <input
              className="input"
              style={{ paddingLeft: 32 }}
              placeholder="Caută participant, grupă, email..."
              value={search}
              onChange={(e) => setSearch(e.target.value)}
            />
          </div>

          <select
            className="select"
            style={{ width: 'auto', minWidth: 140 }}
            value={groupFilter}
            onChange={(e) => setGroupFilter(e.target.value)}
          >
            <option value="ALL">Toate grupele</option>
            {allGroups.map((g) => (
              <option key={g} value={g}>
                Grupa {g}
              </option>
            ))}
          </select>

          <label style={{ display: 'inline-flex', alignItems: 'center', gap: 6, fontSize: 13, cursor: 'pointer' }}>
            <input
              type="checkbox"
              checked={onlyUnsettled}
              onChange={(e) => setOnlyUnsettled(e.target.checked)}
            />
            Doar nedecontați
          </label>
        </div>

        <div style={{ display: 'flex', gap: 8 }}>
          <button
            type="button"
            className="btn btn-secondary btn-sm"
            disabled={isLocked}
            onClick={() => setAddingRole('instructor')}
          >
            <UserPlus size={14} /> + Instructor
          </button>
          <button
            type="button"
            className="btn btn-primary btn-sm"
            disabled={isLocked}
            onClick={() => setAddingRole('participant')}
          >
            <Plus size={14} /> + Participant
          </button>
        </div>
      </div>

      {/* Participants Spreadsheet */}
      <div className="sheet-wrap">
        <table className="sheet-table">
          <thead>
            <tr>
              <th style={{ width: 38 }}>#</th>
              <th style={{ minWidth: 92 }}>Grupă</th>
              <th style={{ minWidth: 165 }}>Participant</th>
              <th style={{ width: 92 }}>Tarif</th>
              {camp.skiDays.map((day) => (
                <th key={day} className="num" style={{ minWidth: 70 }}>
                  {day.slice(5)}
                </th>
              ))}
              <th className="num">Pct</th>
              <th className="num">
                <span style={{ display: 'inline-flex', alignItems: 'center', gap: 4 }}>
                  Total RON
                  <InfoTooltip
                    title="Formulă Total RON Participant"
                    formula="ROUNDUP(Puncte × Tarif, 0) + CostDirectSkiTura + Ajustări"
                    lines={[
                      `A fix: ${report.pricing.fixedPointPriceAdultRounded} | C fix: ${report.pricing.fixedPointPriceChildRounded} RON/pct`,
                      `A real (staff): ${report.pricing.realPointPriceAdultRounded} | C real: ${report.pricing.realPointPriceChildRounded} RON/pct`,
                      'Ajustările (+/- RON, ex. cască neluată -25 RON) se includ automat; urcările „Plătit direct” NU se adaugă.',
                    ]}
                  />
                </span>
              </th>
              <th className="num" style={{ minWidth: 88 }}>
                Avans
              </th>
              <th className="num">Plăți/Rest.</th>
              <th className="num">
                <span style={{ display: 'inline-flex', alignItems: 'center', gap: 4 }}>
                  Sold
                  <InfoTooltip
                    title="Formulă Sold (Balance)"
                    formula="(Avans + Plăți/Restituiri) − Total RON − Donație"
                    lines={[
                      'Pozitiv (+): participantul are de primit bani înapoi (sau îi poate lăsa ca Donație la Recepție).',
                      'Negativ (−): participantul mai are de plătit la recepție.',
                      '0 RON: achitat integral.',
                    ]}
                  />
                </span>
              </th>
              <th style={{ minWidth: 150 }}>Comentariu</th>
            </tr>
          </thead>
          <tbody>
            {filteredParticipants.map((row, idx) => {
              const p = row.participant;
              const unitRate = row.unitPointRateRon;
              const rawPtsCost = row.totalPoints * unitRate;

              return (
                <tr key={p.id}>
                  <td className="tabular" style={{ color: 'var(--ink-400)' }}>
                    {idx + 1}
                  </td>
                  <td>
                    <input
                      className="input-inline"
                      disabled={isLocked}
                      defaultValue={p.currentGroupName ?? ''}
                      placeholder="—"
                      onBlur={(e) => {
                        const val = e.target.value.trim() || null;
                        if (val !== (p.currentGroupName ?? null)) {
                          void handleInlineField(p, { currentGroupName: val });
                        }
                      }}
                    />
                  </td>
                  <td>
                    <div style={{ fontWeight: 600 }}>
                      {p.lastName} {p.firstName}
                    </div>
                    <div style={{ display: 'flex', gap: 4, flexWrap: 'wrap', marginTop: 2 }}>
                      {row.donationRon > 0 && (
                        <span className="badge badge-emerald">Donație {row.donationRon} RON</span>
                      )}
                      {row.adjustmentsRon !== 0 && (
                        <span className="badge badge-sky">
                          Ajust. {row.adjustmentsRon > 0 ? `+${row.adjustmentsRon}` : row.adjustmentsRon}
                        </span>
                      )}
                    </div>
                  </td>
                  <td>
                    <select
                      className="input-inline"
                      disabled={isLocked}
                      style={{ fontSize: 12, fontWeight: 600, padding: '3px 4px' }}
                      value={row.effectiveTier}
                      onChange={(e) => void handleTierChange(p, e.target.value as PricingTier)}
                    >
                      {(Object.keys(TIER_LABELS) as PricingTier[]).map((tier) => (
                        <option key={tier} value={tier}>
                          {TIER_LABELS[tier]}
                        </option>
                      ))}
                    </select>
                  </td>
                  {camp.skiDays.map((day) => {
                    const pts = row.pointsByDay[day] ?? 0;
                    const hasDup = cellHasDup.has(`${p.id}::${day}`);
                    return (
                      <td key={day} className="num">
                        <button
                          type="button"
                          className={`points-cell-btn tabular ${hasDup ? 'has-dup' : ''}`}
                          title="Click pentru lista exactă de urcări & editare"
                          onClick={() => setDrawerTarget({ person: p, day })}
                        >
                          {hasDup && <AlertTriangle size={11} />}
                          {pts}
                        </button>
                      </td>
                    );
                  })}
                  <td className="num tabular" style={{ fontWeight: 700 }}>
                    {row.totalPoints}
                  </td>
                  <td className="num tabular" style={{ fontWeight: 700 }}>
                    <span style={{ display: 'inline-flex', alignItems: 'center', gap: 4, justifyContent: 'flex-end' }}>
                      {row.totalRon}
                      <InfoTooltip
                        title={`Calcul Total — ${p.firstName} ${p.lastName}`}
                        formula={`ROUNDUP(${row.totalPoints} × ${unitRate}, 0)${row.directCostRon > 0 ? ` + ${row.directCostRon}` : ''}${row.adjustmentsRon !== 0 ? ` ${row.adjustmentsRon > 0 ? '+' : '−'} ${Math.abs(row.adjustmentsRon)}` : ''} = ${row.totalRon} RON`}
                        lines={[
                          `Tarif aplicat: ${TIER_LABELS[row.effectiveTier]} (${unitRate} RON/pct)`,
                          `Cost puncte brut: ${rawPtsCost.toFixed(2)} RON → ROUNDUP: ${row.pointsCostRon} RON`,
                          ...(row.directCostRon > 0
                            ? [`Urcări Ski de Tură prin tabără: +${row.directCostRon} RON`]
                            : []),
                          ...(p.adjustments ?? []).map(
                            (a) => `Ajustare: ${a.amountRon > 0 ? `+${a.amountRon}` : a.amountRon} RON (${a.reason})`,
                          ),
                          ...(row.paidDirectlyRon > 0
                            ? [`Plătit direct de participant (exclus): ${row.paidDirectlyRon} RON`]
                            : []),
                        ]}
                      />
                    </span>
                  </td>
                  <td className="num">
                    <input
                      type="number"
                      className="input-inline tabular"
                      style={{ textAlign: 'right' }}
                      disabled={isLocked}
                      defaultValue={p.deposit}
                      onBlur={(e) => {
                        const val = Number(e.target.value) || 0;
                        if (val !== p.deposit) void handleInlineField(p, { deposit: val });
                      }}
                    />
                  </td>
                  <td className="num tabular" style={{ color: 'var(--ink-500)' }}>
                    {row.additionalPaymentsRon > 0
                      ? `+${row.additionalPaymentsRon}`
                      : row.additionalPaymentsRon}
                  </td>
                  <td className="num tabular">
                    <span style={{ display: 'inline-flex', alignItems: 'center', gap: 4, justifyContent: 'flex-end' }}>
                      <span
                        className={`badge ${
                          row.balanceRon === 0
                            ? 'badge-spruce'
                            : row.balanceRon > 0
                              ? 'badge-emerald'
                              : 'badge-crimson'
                        }`}
                      >
                        {row.balanceRon > 0 ? `+${row.balanceRon}` : row.balanceRon}
                      </span>
                      <InfoTooltip
                        title={`Sold — ${p.firstName} ${p.lastName}`}
                        formula={`(${row.depositRon} + ${row.additionalPaymentsRon}) − ${row.totalRon}${row.donationRon > 0 ? ` − ${row.donationRon} donație` : ''} = ${row.balanceRon} RON`}
                        lines={[
                          ...(row.donationRon > 0
                            ? [`Donație lăsată din rest: ${row.donationRon} RON (păstrată în casierie).`]
                            : []),
                          row.balanceRon < 0
                            ? `Mai are de achitat ${Math.abs(row.balanceRon)} RON la recepție.`
                            : row.balanceRon > 0
                              ? `Are de primit înapoi ${row.balanceRon} RON.`
                              : 'Decontat complet (0 RON).',
                        ]}
                      />
                    </span>
                  </td>
                  <td>
                    <input
                      className="input-inline"
                      disabled={isLocked}
                      defaultValue={p.comment ?? ''}
                      placeholder="Notiță..."
                      onBlur={(e) => {
                        const val = e.target.value.trim() || null;
                        if (val !== (p.comment ?? null)) {
                          void handleInlineField(p, { comment: val });
                        }
                      }}
                    />
                  </td>
                </tr>
              );
            })}
          </tbody>
          <tfoot>
            <tr>
              <td colSpan={4}>Total Participanți ({filteredParticipants.length})</td>
              {camp.skiDays.map((day) => {
                const sumDay = filteredParticipants.reduce((s, r) => s + (r.pointsByDay[day] ?? 0), 0);
                return (
                  <td key={day} className="num tabular">
                    {sumDay}
                  </td>
                );
              })}
              <td className="num tabular">
                {filteredParticipants.reduce((s, r) => s + r.totalPoints, 0)}
              </td>
              <td className="num tabular">{report.totals.totalBilledRon} RON</td>
              <td className="num tabular">{report.totals.totalDepositsRon}</td>
              <td className="num tabular">{report.totals.totalAdditionalPaymentsRon}</td>
              <td className="num tabular">{report.totals.totalBalanceRon} RON</td>
              <td />
            </tr>
          </tfoot>
        </table>
      </div>

      {/* Instructors Section */}
      <div className="card">
        <div className="card-header">
          <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
            <h3 style={{ fontSize: 15 }}>Instructori (Puncte pe cartele de Adult)</h3>
            <InfoTooltip
              title="Cum intră punctele instructorilor în calcule"
              formula={`Cost real instructori = ${report.totals.instructorPoints} pct × ${report.pricing.realPointPriceAdult.toFixed(3)} RON/pct = ${report.moneyBalance.amountSpentInstructorsRealRon.toFixed(2)} RON`}
              lines={[
                'Punctele instructorilor NU se adaugă pe nota participanților.',
                'Ele intră întotdeauna în Points Control (Adulți) și în Money Balance al taberei (acoperite din diferența dintre tariful fix facturat și tariful real redus 20%).',
              ]}
            />
          </div>
          <span className="badge badge-spruce tabular">
            Total: {report.totals.instructorPoints} pct ({report.moneyBalance.amountSpentInstructorsRealRon.toFixed(0)} RON cost real)
          </span>
        </div>
        <div className="sheet-wrap" style={{ border: 'none', borderRadius: 0 }}>
          <table className="sheet-table">
            <thead>
              <tr>
                <th style={{ width: 38 }}>#</th>
                <th>Instructor</th>
                {camp.skiDays.map((day) => (
                  <th key={day} className="num">
                    {day.slice(5)}
                  </th>
                ))}
                <th className="num">Total Puncte</th>
              </tr>
            </thead>
            <tbody>
              {report.instructors.map((row, idx) => (
                <tr key={row.participant.id}>
                  <td className="tabular" style={{ color: 'var(--ink-400)' }}>
                    {idx + 1}
                  </td>
                  <td style={{ fontWeight: 600 }}>
                    {row.participant.lastName} {row.participant.firstName}
                  </td>
                  {camp.skiDays.map((day) => (
                    <td key={day} className="num">
                      <button
                        type="button"
                        className="points-cell-btn tabular"
                        onClick={() => setDrawerTarget({ person: row.participant, day })}
                      >
                        {row.pointsByDay[day] ?? 0}
                      </button>
                    </td>
                  ))}
                  <td className="num tabular" style={{ fontWeight: 700 }}>
                    {row.totalPoints}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>

      {/* Add Participant / Instructor Modal */}
      {addingRole && (
        <div className="overlay" onClick={() => setAddingRole(null)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <div className="card-header">
              <h3 style={{ fontSize: 17 }}>
                {addingRole === 'instructor' ? 'Adaugă Instructor' : 'Adaugă Participant'}
              </h3>
              <button type="button" className="btn btn-ghost btn-sm" onClick={() => setAddingRole(null)}>
                ✕
              </button>
            </div>
            <form onSubmit={handleAddPerson} className="card-body" style={{ display: 'grid', gap: 12 }}>
              <div className="two-col-grid">
                <div>
                  <label className="field-label">Nume (Last Name)</label>
                  <input className="input" required value={newLast} onChange={(e) => setNewLast(e.target.value)} />
                </div>
                <div>
                  <label className="field-label">Prenume (First Name)</label>
                  <input className="input" required value={newFirst} onChange={(e) => setNewFirst(e.target.value)} />
                </div>
              </div>
              <div>
                <label className="field-label">Email (pentru Portal OTP / Instructor)</label>
                <input
                  type="email"
                  className="input"
                  placeholder="optional@example.com"
                  value={newEmail}
                  onChange={(e) => setNewEmail(e.target.value)}
                />
              </div>
              {addingRole === 'participant' && (
                <div className="two-col-grid">
                  <div>
                    <label className="field-label">Grupă / Instructor</label>
                    <input className="input" placeholder="ex. Alex" value={newGroup} onChange={(e) => setNewGroup(e.target.value)} />
                  </div>
                  <div>
                    <label className="field-label">Avans inițial (RON)</label>
                    <input
                      type="number"
                      className="input tabular"
                      value={newDeposit}
                      onChange={(e) => setNewDeposit(Number(e.target.value))}
                    />
                  </div>
                </div>
              )}
              <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8, marginTop: 6 }}>
                <button type="button" className="btn btn-secondary" onClick={() => setAddingRole(null)}>
                  Anulează
                </button>
                <button type="submit" className="btn btn-primary">
                  Salvează
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Lift Details Drawer */}
      {drawerTarget && (
        <div className="drawer-overlay" onClick={() => setDrawerTarget(null)}>
          <div className="drawer" onClick={(e) => e.stopPropagation()}>
            <div className="card-header">
              <div>
                <h3 style={{ fontSize: 16 }}>
                  {drawerTarget.person.firstName} {drawerTarget.person.lastName}
                </h3>
                <div style={{ fontSize: 12.5, color: 'var(--ink-500)' }}>
                  Urcări în data de <strong className="tabular">{drawerTarget.day}</strong>
                </div>
              </div>
              <button type="button" className="btn btn-ghost btn-sm" onClick={() => setDrawerTarget(null)}>
                ✕
              </button>
            </div>

            <div className="drawer-body" style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
              {drawerEvents.length === 0 ? (
                <p style={{ color: 'var(--ink-500)', margin: 0 }}>
                  Nicio urcare înregistrată în această zi.
                </p>
              ) : (
                <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
                  {drawerEvents.map((ev) => {
                    const isDup = duplicateEventIds.has(ev.id);
                    return (
                      <div
                        key={ev.id}
                        style={{
                          border: `1px solid ${isDup ? 'var(--amber-700)' : 'var(--border-subtle)'}`,
                          background: isDup ? 'var(--amber-100)' : 'var(--surface-canvas)',
                          borderRadius: 'var(--radius-md)',
                          padding: '10px 12px',
                          display: 'flex',
                          justifyContent: 'space-between',
                          alignItems: 'center',
                          gap: 10,
                        }}
                      >
                        <div>
                          <div style={{ fontWeight: 600, display: 'flex', alignItems: 'center', gap: 6, flexWrap: 'wrap' }}>
                            <span>{ev.liftName}</span>
                            {ev.isGuestLift && <span className="badge badge-sky">Altă grupă</span>}
                            {ev.paidDirectlyByParticipant && (
                              <span className="badge badge-emerald">Plătit direct</span>
                            )}
                            {isDup && <span className="badge badge-amber">Posibilă dublură &lt;3m</span>}
                          </div>
                          <div style={{ fontSize: 11.5, color: 'var(--ink-500)', marginTop: 2 }}>
                            {ev.locationName} · {ev.timestamp.slice(11, 16)} · sursă: {ev.source}
                          </div>
                        </div>

                        <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                          <span className="badge badge-spruce tabular">
                            {ev.pricingMode === 'points' ? `${ev.points} pct` : `${ev.directCostRon} RON`}
                          </span>
                          {!isLocked && (
                            <button
                              type="button"
                              className="btn btn-danger btn-sm"
                              title="Șterge urcarea (soft delete cu audit)"
                              onClick={() =>
                                repo.updateLiftEvent(camp.id, ev.id, { deleted: true }, 'Admin')
                              }
                            >
                              <Trash2 size={13} />
                            </button>
                          )}
                        </div>
                      </div>
                    );
                  })}
                </div>
              )}

              {!isLocked && (
                <form
                  onSubmit={handleAddManualLift}
                  className="card"
                  style={{ padding: 14, display: 'grid', gap: 10, marginTop: 8 }}
                >
                  <div style={{ fontWeight: 700, fontSize: 13.5 }}>Adaugă / Corectează manual</div>

                  {camp.campType === 'ski_touring' && (
                    <div style={{ display: 'flex', gap: 6 }}>
                      <button
                        type="button"
                        className={`btn btn-sm ${manualMode === 'points' ? 'btn-primary' : 'btn-secondary'}`}
                        onClick={() => setManualMode('points')}
                      >
                        Puncte Poiana
                      </button>
                      <button
                        type="button"
                        className={`btn btn-sm ${manualMode === 'direct_ron' ? 'btn-primary' : 'btn-secondary'}`}
                        onClick={() => setManualMode('direct_ron')}
                      >
                        Cost RON (Alte zone)
                      </button>
                    </div>
                  )}

                  {manualMode === 'points' ? (
                    <>
                      <select
                        className="select"
                        value={manualLiftId}
                        onChange={(e) => setManualLiftId(e.target.value)}
                      >
                        {camp.lifts.map((l) => (
                          <option key={l.id} value={l.id}>
                            {l.name} ({l.defaultPoints} pct)
                          </option>
                        ))}
                        <option value="custom-pts">Ajustare manuală puncte (+/-)</option>
                      </select>
                      {manualLiftId === 'custom-pts' && (
                        <input
                          type="number"
                          className="input tabular"
                          value={manualCustomPts}
                          onChange={(e) => setManualCustomPts(Number(e.target.value))}
                          placeholder="Număr puncte"
                        />
                      )}
                    </>
                  ) : (
                    <>
                      <input
                        className="input"
                        placeholder="Locație (ex. Sinaia, Bâlea)"
                        value={manualDirectLocation}
                        onChange={(e) => setManualDirectLocation(e.target.value)}
                      />
                      <input
                        className="input"
                        placeholder="Mijloc urcare (ex. Telecabina)"
                        value={manualDirectName}
                        onChange={(e) => setManualDirectName(e.target.value)}
                      />
                      <input
                        type="number"
                        className="input tabular"
                        placeholder="Cost (RON)"
                        value={manualDirectRon}
                        onChange={(e) => setManualDirectRon(Number(e.target.value))}
                      />
                      <label style={{ display: 'flex', alignItems: 'center', gap: 6, fontSize: 13 }}>
                        <input
                          type="checkbox"
                          checked={manualPaidDirectly}
                          onChange={(e) => setManualPaidDirectly(e.target.checked)}
                        />
                        Plătit direct de participant (0 RON la decont)
                      </label>
                    </>
                  )}

                  <button type="submit" className="btn btn-primary btn-sm">
                    <Plus size={14} /> Adaugă urcare
                  </button>
                </form>
              )}
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
