import { useEffect, useMemo, useState } from 'react';
import {
  AlertTriangle,
  Bell,
  Check,
  Copy,
  CreditCard,
  Lock,
  Phone,
  Plus,
  Trash2,
  UserPlus,
} from 'lucide-react';
import {
  calculateCampFinancialReport,
  DEFAULT_LOW_CARD_POINTS_THRESHOLD,
  DUPLICATE_LIFT_WINDOW_MS,
  POIANA_BRASOV_LOCATION_NAME,
} from '@pdf-points/shared';
import type {
  AlertType,
  Camp,
  LiftEvent,
  LiftType,
  Participant,
} from '@pdf-points/shared';
import type { CampBundle } from '../../data/repository';
import { useAppContext } from '../../data/repositoryContext';

const LIFT_ICON_BY_TYPE: Record<LiftType, string> = {
  cable_car: '/assets/images/skilifts/cable-car-2.png',
  gondola: '/assets/images/skilifts/gondola-1.png',
  chairlift: '/assets/images/skilifts/chairlift-1.png',
  skilift: '/assets/images/skilifts/ski-lift-2.png',
  other: '/assets/images/skilifts/gondola-1.png',
};

const COPY = {
  ro: {
    title: 'Instructor PWA',
    camp: 'Tabără',
    instructor: 'Instructor',
    day: 'Zi schi',
    cards: 'Cartelele mele (sold estimat)',
    lowPoints: 'Sold mic',
    myGroup: 'Grupa mea',
    addLift: 'Adaugă urcare',
    alerts: 'Alertă 1-tap',
    whatsapp: 'Copiază raport',
    copied: 'Copiat pt. WhatsApp ✓',
    selectLift: '1. Alege instalația',
    selectPeople: '2. Participanți + Instructor',
    addGuest: 'Adaugă participant din altă grupă (one-off)',
    guestPlaceholder: 'Caută nume din tabără...',
    cardOverride: 'Cartelă folosită (opțional override)',
    cardAuto: 'Automat (cartela mea A / C)',
    saveLift: 'Salvează urcarea',
    lockedNotice: 'Tabăra este blocată de admin — editarea nu mai este permisă.',
    pointsMode: 'Puncte Poiana Brașov',
    ronMode: 'Altă zonă (RON)',
    paidDirectly: 'Plătit direct de participant (0 RON la decont)',
    dupWarn: 'Atenție: urcare identică înregistrată în ultimele 3 minute pentru:',
    confirmAnyway: 'Salvează oricum',
    cancel: 'Anulează',
    noGroupStudents: 'Niciun participant în grupă. Adaugă din Admin sau bifează Guest.',
    alertSent: 'Alertă trimisă!',
  },
  en: {
    title: 'Instructor PWA',
    camp: 'Camp',
    instructor: 'Instructor',
    day: 'Ski Day',
    cards: 'My Ski Pass Cards (est. balance)',
    lowPoints: 'Low balance',
    myGroup: 'My Group',
    addLift: 'Add Lift',
    alerts: '1-Tap Alert',
    whatsapp: 'Copy Summary',
    copied: 'Copied for WhatsApp ✓',
    selectLift: '1. Select Lift',
    selectPeople: '2. Students + Instructor',
    addGuest: 'Add guest participant from another group (one-off)',
    guestPlaceholder: 'Search camp participant...',
    cardOverride: 'Card used (optional override)',
    cardAuto: 'Automatic (my A / C card)',
    saveLift: 'Save Lift',
    lockedNotice: 'Camp is locked by admin — editing is disabled.',
    pointsMode: 'Poiana Brașov Points',
    ronMode: 'Other Resort (RON)',
    paidDirectly: 'Paid directly by participant (0 RON camp settlement)',
    dupWarn: 'Warning: identical lift recorded within last 3 minutes for:',
    confirmAnyway: 'Save anyway',
    cancel: 'Cancel',
    noGroupStudents: 'No students assigned to this group yet.',
    alertSent: 'Alert sent!',
  },
} as const;

export function InstructorPwaPage() {
  const { repo, version, lang } = useAppContext();
  const t = COPY[lang];

  const [camps, setCamps] = useState<Camp[]>([]);
  const [selectedCampId, setSelectedCampId] = useState<string>('');
  const [bundle, setBundle] = useState<CampBundle | null>(null);
  const [selectedInstructorId, setSelectedInstructorId] = useState<string>('');
  const [selectedDay, setSelectedDay] = useState<string>('');
  const [copiedNotice, setCopiedNotice] = useState(false);

  // Add Lift Sheet state
  const [showAddLift, setShowAddLift] = useState(false);
  const [pricingMode, setPricingMode] = useState<'points' | 'direct_ron'>('points');
  const [selectedLiftId, setSelectedLiftId] = useState<string>('');
  const [customLocation, setCustomLocation] = useState('Sinaia');
  const [customLiftName, setCustomLiftName] = useState('Telegondola');
  const [customRon, setCustomRon] = useState(80);
  const [paidDirectly, setPaidDirectly] = useState(false);
  const [selectedPersonIds, setSelectedPersonIds] = useState<string[]>([]);
  const [guestSearch, setGuestSearch] = useState('');
  const [guestIds, setGuestIds] = useState<string[]>([]);
  const [cardOverrideId, setCardOverrideId] = useState<string>('AUTO');
  const [dupWarningNames, setDupWarningNames] = useState<string[] | null>(null);

  // Quick 1-tap Alert modal
  const [showAlerts, setShowAlerts] = useState(false);
  const [alertNotice, setAlertNotice] = useState(false);

  // Inspect single person's lifts for selected day
  const [inspectPerson, setInspectPerson] = useState<Participant | null>(null);

  useEffect(() => {
    void (async () => {
      const list = await repo.listCamps();
      setCamps(list);
      if (list.length > 0 && !selectedCampId) {
        setSelectedCampId(list[0].id);
      }
    })();
  }, [repo, version, selectedCampId]);

  useEffect(() => {
    if (!selectedCampId) return;
    void (async () => {
      const b = await repo.getCampBundle(selectedCampId);
      setBundle(b);
      if (!b) return;
      const instrs = b.participants.filter((p) => p.isInstructor);
      if (instrs.length > 0 && !instrs.some((i) => i.id === selectedInstructorId)) {
        setSelectedInstructorId(instrs[0].id);
      }
      if (b.camp.skiDays.length > 0 && !b.camp.skiDays.includes(selectedDay)) {
        setSelectedDay(b.camp.skiDays[0]);
      }
      if (b.camp.lifts.length > 0 && !b.camp.lifts.some((l) => l.id === selectedLiftId)) {
        setSelectedLiftId(b.camp.lifts[2]?.id ?? b.camp.lifts[0].id);
      }
    })();
  }, [repo, version, selectedCampId, selectedInstructorId, selectedDay, selectedLiftId]);

  const report = useMemo(() => {
    if (!bundle) return null;
    return calculateCampFinancialReport({
      camp: bundle.camp,
      participants: bundle.participants,
      liftEvents: bundle.liftEvents,
      payments: bundle.payments,
      cards: bundle.cards,
      cardTransactions: bundle.cardTransactions,
      expenses: bundle.expenses,
    });
  }, [bundle]);

  const instructors = useMemo(
    () => bundle?.participants.filter((p) => p.isInstructor) ?? [],
    [bundle],
  );
  const currentInstructor =
    instructors.find((i) => i.id === selectedInstructorId) ?? instructors[0] ?? null;

  const groupStudents = useMemo(() => {
    if (!bundle || !currentInstructor) return [];
    const instrGroup = bundle.groups.find(
      (g) => g.instructorUid === currentInstructor.id || g.instructorUid === currentInstructor.linkedUserId,
    );
    return bundle.participants.filter((p) => {
      if (p.isInstructor) return false;
      if (instrGroup && p.currentGroupId === instrGroup.id) return true;
      if (
        p.currentGroupName &&
        p.currentGroupName.toLowerCase().includes(currentInstructor.firstName.toLowerCase())
      ) {
        return true;
      }
      return false;
    });
  }, [bundle, currentInstructor]);

  const otherCampParticipants = useMemo(() => {
    if (!bundle) return [];
    const myIds = new Set(groupStudents.map((s) => s.id));
    const q = guestSearch.trim().toLowerCase();
    return bundle.participants.filter((p) => {
      if (p.isInstructor || myIds.has(p.id)) return false;
      if (!q) return false;
      return `${p.firstName} ${p.lastName} ${p.currentGroupName ?? ''}`.toLowerCase().includes(q);
    });
  }, [bundle, groupStudents, guestSearch]);

  const myCards = useMemo(() => {
    if (!report || !currentInstructor) return [];
    return report.cardReconciliations.filter(
      (cr) =>
        cr.card.assignedInstructorUid === currentInstructor.id ||
        (cr.card.assignedInstructorName ?? '')
          .toLowerCase()
          .includes(currentInstructor.firstName.toLowerCase()),
    );
  }, [report, currentInstructor]);

  const dayPointsByPerson = useMemo(() => {
    const map = new Map<string, number>();
    if (!bundle) return map;
    for (const ev of bundle.liftEvents) {
      if (!ev.deleted && ev.day === selectedDay && ev.pricingMode === 'points') {
        map.set(ev.personId, (map.get(ev.personId) ?? 0) + ev.points);
      }
    }
    return map;
  }, [bundle, selectedDay]);

  if (!bundle || !report) {
    return (
      <div className="pwa-shell">
        <p style={{ color: 'var(--ink-500)' }}>Se încarcă datele offline...</p>
      </div>
    );
  }

  const { camp } = bundle;
  const isLocked = camp.status === 'locked' || camp.status === 'archived';

  const openAddLiftModal = () => {
    setPricingMode('points');
    setGuestIds([]);
    setGuestSearch('');
    setCardOverrideId('AUTO');
    setDupWarningNames(null);
    const defaultSelected = [
      ...groupStudents.map((s) => s.id),
      ...(currentInstructor ? [currentInstructor.id] : []),
    ];
    setSelectedPersonIds(defaultSelected);
    setShowAddLift(true);
  };

  const togglePerson = (id: string) => {
    setSelectedPersonIds((prev) =>
      prev.includes(id) ? prev.filter((x) => x !== id) : [...prev, id],
    );
  };

  const resolveCardForPerson = (person: Participant): { cardId: string | null; cardType: 'A' | 'C' } => {
    const neededType = person.isInstructor
      ? 'A'
      : (person.pricingCategoryOverride ?? camp.pricingCategory);
    if (cardOverrideId !== 'AUTO') {
      const explicit = bundle.cards.find((c) => c.id === cardOverrideId);
      if (explicit) return { cardId: explicit.id, cardType: explicit.cardType };
    }
    const matching = myCards.find((cr) => cr.card.cardType === neededType && cr.estimatedRemaining > 0) ??
      myCards.find((cr) => cr.card.cardType === neededType);
    return { cardId: matching?.card.id ?? null, cardType: neededType };
  };

  const commitAddLifts = async (skipDuplicateCheck = false) => {
    if (!currentInstructor || selectedPersonIds.length === 0 || isLocked) return;
    const now = new Date();
    const nowIso = now.toISOString();
    const liftDef = camp.lifts.find((l) => l.id === selectedLiftId) ?? camp.lifts[0];
    const liftName = pricingMode === 'points' ? liftDef.name : customLiftName.trim() || 'Urcare externă';

    // Duplicate detection (< 3 min)
    if (!skipDuplicateCheck) {
      const dupNames: string[] = [];
      for (const pid of selectedPersonIds) {
        const recent = bundle.liftEvents.find(
          (e) =>
            !e.deleted &&
            e.personId === pid &&
            e.liftName.toLowerCase() === liftName.toLowerCase() &&
            Math.abs(now.getTime() - Date.parse(e.timestamp)) <= DUPLICATE_LIFT_WINDOW_MS,
        );
        if (recent) {
          const person = bundle.participants.find((p) => p.id === pid);
          if (person) dupNames.push(`${person.firstName} ${person.lastName}`);
        }
      }
      if (dupNames.length > 0) {
        setDupWarningNames(dupNames);
        return;
      }
    }

    const myStudentIds = new Set(groupStudents.map((s) => s.id));
    const events: LiftEvent[] = [];
    for (const pid of selectedPersonIds) {
      const person = bundle.participants.find((p) => p.id === pid);
      if (!person) continue;
      const { cardId, cardType } = resolveCardForPerson(person);
      events.push({
        id: `ev-${crypto.randomUUID().slice(0, 8)}`,
        day: selectedDay,
        timestamp: nowIso,
        personId: person.id,
        personIsInstructor: person.isInstructor,
        personGroupIdAtTime: person.currentGroupId ?? null,
        recordedByUid: currentInstructor.id,
        isGuestLift: !person.isInstructor && !myStudentIds.has(person.id),
        pricingMode,
        liftId: pricingMode === 'points' ? liftDef.id : `custom-${Date.now()}`,
        liftName,
        liftType: pricingMode === 'points' ? liftDef.type : 'other',
        locationName:
          pricingMode === 'points' ? POIANA_BRASOV_LOCATION_NAME : customLocation.trim() || 'Alte zone',
        points: pricingMode === 'points' ? liftDef.defaultPoints : 0,
        directCostRon: pricingMode === 'direct_ron' ? Number(customRon) || 0 : 0,
        paidDirectlyByParticipant: pricingMode === 'direct_ron' ? paidDirectly : false,
        cardId: pricingMode === 'points' ? cardId : null,
        cardType: pricingMode === 'points' ? cardType : null,
        source: 'pwa_instructor',
        createdAt: nowIso,
      });
    }

    await repo.addLiftEvents(
      camp.id,
      events,
      `${currentInstructor.firstName} ${currentInstructor.lastName}`,
    );
    setShowAddLift(false);
    setDupWarningNames(null);
  };

  const handleCopyWhatsApp = async () => {
    const lines = [
      `${camp.name} — ${currentInstructor ? `${currentInstructor.firstName}` : 'Group'} (${selectedDay})`,
      '',
      ...groupStudents.map((s) => `${s.firstName} ${s.lastName}: ${dayPointsByPerson.get(s.id) ?? 0} pts`),
      ...(currentInstructor
        ? [`${currentInstructor.firstName} ${currentInstructor.lastName} (Instructor): ${dayPointsByPerson.get(currentInstructor.id) ?? 0} pts`]
        : []),
    ];
    await navigator.clipboard.writeText(lines.join('\n'));
    setCopiedNotice(true);
    setTimeout(() => setCopiedNotice(false), 2500);
  };

  const handleSendAlert = async (type: AlertType, message: string) => {
    if (!currentInstructor) return;
    await repo.addAlert(camp.id, {
      id: `al-${crypto.randomUUID().slice(0, 6)}`,
      type,
      createdByUid: currentInstructor.id,
      createdByName: `${currentInstructor.firstName} ${currentInstructor.lastName}`,
      message,
      status: 'open',
      createdAt: new Date().toISOString(),
    });
    setShowAlerts(false);
    setAlertNotice(true);
    setTimeout(() => setAlertNotice(false), 2500);
  };

  return (
    <div className="pwa-shell">
      {/* Top selectors (Camp, Instructor, Day) */}
      <div className="card" style={{ padding: 14, marginBottom: 14, display: 'grid', gap: 10 }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <h1 style={{ fontSize: 18 }}>{t.title}</h1>
          <span className="badge badge-spruce">{camp.campType.replace('_', ' ')}</span>
        </div>

        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 8 }}>
          <div>
            <label className="field-label">{t.camp}</label>
            <select
              className="select"
              value={selectedCampId}
              onChange={(e) => setSelectedCampId(e.target.value)}
            >
              {camps.map((c) => (
                <option key={c.id} value={c.id}>
                  {c.name}
                </option>
              ))}
            </select>
          </div>
          <div>
            <label className="field-label">{t.instructor}</label>
            <select
              className="select"
              value={currentInstructor?.id ?? ''}
              onChange={(e) => setSelectedInstructorId(e.target.value)}
            >
              {instructors.map((i) => (
                <option key={i.id} value={i.id}>
                  {i.firstName} {i.lastName}
                </option>
              ))}
            </select>
          </div>
        </div>

        {/* Day selector pills */}
        <div style={{ display: 'flex', gap: 6, overflowX: 'auto', paddingBottom: 2 }}>
          {camp.skiDays.map((day) => (
            <button
              key={day}
              type="button"
              className={`btn btn-sm tabular ${selectedDay === day ? 'btn-primary' : 'btn-secondary'}`}
              onClick={() => setSelectedDay(day)}
            >
              {day.slice(5)}
            </button>
          ))}
        </div>
      </div>

      {isLocked && (
        <div
          className="card"
          style={{
            padding: '10px 14px',
            marginBottom: 12,
            background: 'var(--amber-100)',
            color: 'var(--amber-700)',
            display: 'flex',
            alignItems: 'center',
            gap: 8,
          }}
        >
          <Lock size={15} />
          <span>{t.lockedNotice}</span>
        </div>
      )}

      {alertNotice && (
        <div
          className="card"
          style={{
            padding: '10px 14px',
            marginBottom: 12,
            background: 'var(--emerald-100)',
            color: 'var(--emerald-700)',
            fontWeight: 600,
          }}
        >
          ✓ {t.alertSent}
        </div>
      )}

      {/* Physical Card Live Balance Strip */}
      {myCards.length > 0 && (
        <div style={{ marginBottom: 12 }}>
          <div style={{ fontSize: 12, fontWeight: 600, color: 'var(--ink-500)', marginBottom: 6 }}>
            {t.cards}
          </div>
          <div className="pwa-card-strip">
            {myCards.map((cr) => {
              const isLow = cr.estimatedRemaining <= DEFAULT_LOW_CARD_POINTS_THRESHOLD;
              return (
                <div key={cr.card.id} className={`pwa-card-pill ${isLow ? 'low' : ''}`}>
                  <CreditCard size={16} color={isLow ? 'var(--amber-700)' : 'var(--spruce-700)'} />
                  <div>
                    <div style={{ fontSize: 12, fontWeight: 700 }}>
                      {cr.card.cardType} · {cr.card.serialNumber}
                    </div>
                    <div className="tabular" style={{ fontSize: 12, color: isLow ? 'var(--amber-700)' : 'var(--ink-500)' }}>
                      ~{cr.estimatedRemaining} pct {isLow ? `⚠ ${t.lowPoints}` : ''}
                    </div>
                  </div>
                </div>
              );
            })}
          </div>
        </div>
      )}

      {/* Instructor + Group Students List */}
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 8 }}>
        <h2 style={{ fontSize: 16 }}>
          {t.myGroup} ({groupStudents.length})
        </h2>
        <button type="button" className="btn btn-ghost btn-sm" onClick={handleCopyWhatsApp}>
          <Copy size={14} /> {copiedNotice ? t.copied : t.whatsapp}
        </button>
      </div>

      {currentInstructor && (
        <div
          className="pwa-student-row"
          style={{ background: 'var(--spruce-50)', borderColor: 'var(--spruce-600)' }}
          onClick={() => setInspectPerson(currentInstructor)}
        >
          <div>
            <div style={{ fontWeight: 700 }}>
              {currentInstructor.firstName} {currentInstructor.lastName}
            </div>
            <div style={{ fontSize: 12, color: 'var(--spruce-700)' }}>Instructor (Cartelă Adult A)</div>
          </div>
          <span className="badge badge-spruce tabular" style={{ fontSize: 13, padding: '4px 10px' }}>
            {dayPointsByPerson.get(currentInstructor.id) ?? 0} pct
          </span>
        </div>
      )}

      {groupStudents.map((s) => (
        <div key={s.id} className="pwa-student-row">
          <div style={{ flex: 1, cursor: 'pointer' }} onClick={() => setInspectPerson(s)}>
            <div style={{ fontWeight: 600 }}>
              {s.firstName} {s.lastName}
            </div>
            <div style={{ fontSize: 12, color: 'var(--ink-500)' }}>
              {s.pricingCategoryOverride ? `Tarif ${s.pricingCategoryOverride} · ` : ''}
              Tap pt. istoric {selectedDay.slice(5)}
            </div>
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
            {s.phone && (
              <a
                href={`tel:${s.phone}`}
                className="btn btn-secondary btn-sm"
                title={s.phone}
                aria-label={`Call ${s.firstName}`}
              >
                <Phone size={14} />
              </a>
            )}
            <button
              type="button"
              className="badge badge-spruce tabular"
              style={{ border: 'none', fontSize: 13, padding: '5px 10px', cursor: 'pointer' }}
              onClick={() => setInspectPerson(s)}
            >
              {dayPointsByPerson.get(s.id) ?? 0} pct
            </button>
          </div>
        </div>
      ))}

      {groupStudents.length === 0 && (
        <p style={{ color: 'var(--ink-500)', textAlign: 'center', padding: 18 }}>
          {t.noGroupStudents}
        </p>
      )}

      {/* Sticky Glove-Friendly Bottom Action Bar */}
      <div className="pwa-fab-bar">
        <div className="pwa-fab-inner">
          <button
            type="button"
            className="btn btn-secondary btn-lg"
            onClick={() => setShowAlerts(true)}
          >
            <Bell size={18} /> {t.alerts}
          </button>
          <button
            type="button"
            className="btn btn-primary btn-lg"
            style={{ flex: 1 }}
            disabled={isLocked}
            onClick={openAddLiftModal}
          >
            <Plus size={19} /> {t.addLift}
          </button>
        </div>
      </div>

      {/* Add Lift Modal (Glove-friendly) */}
      {showAddLift && (
        <div className="overlay" onClick={() => setShowAddLift(false)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <div className="card-header">
              <h2 style={{ fontSize: 17 }}>
                {t.addLift} · <span className="tabular">{selectedDay}</span>
              </h2>
              <button type="button" className="btn btn-ghost btn-sm" onClick={() => setShowAddLift(false)}>
                ✕
              </button>
            </div>

            <div className="card-body" style={{ display: 'grid', gap: 16 }}>
              {camp.campType === 'ski_touring' && (
                <div style={{ display: 'flex', gap: 8 }}>
                  <button
                    type="button"
                    className={`btn btn-sm ${pricingMode === 'points' ? 'btn-primary' : 'btn-secondary'}`}
                    style={{ flex: 1 }}
                    onClick={() => setPricingMode('points')}
                  >
                    {t.pointsMode}
                  </button>
                  <button
                    type="button"
                    className={`btn btn-sm ${pricingMode === 'direct_ron' ? 'btn-primary' : 'btn-secondary'}`}
                    style={{ flex: 1 }}
                    onClick={() => setPricingMode('direct_ron')}
                  >
                    {t.ronMode}
                  </button>
                </div>
              )}

              <div>
                <div className="field-label">{t.selectLift}</div>
                {pricingMode === 'points' ? (
                  <div className="pwa-lift-grid">
                    {camp.lifts.map((l) => (
                      <button
                        key={l.id}
                        type="button"
                        className={`pwa-lift-tile ${selectedLiftId === l.id ? 'selected' : ''}`}
                        onClick={() => setSelectedLiftId(l.id)}
                      >
                        <img src={LIFT_ICON_BY_TYPE[l.type]} alt="" />
                        <div style={{ minWidth: 0 }}>
                          <div style={{ fontWeight: 600, fontSize: 12.5, lineHeight: 1.2 }}>
                            {l.name}
                          </div>
                          <div className="tabular" style={{ fontSize: 11.5, color: 'var(--spruce-700)', fontWeight: 700 }}>
                            {l.defaultPoints} pct
                          </div>
                        </div>
                      </button>
                    ))}
                  </div>
                ) : (
                  <div style={{ display: 'grid', gap: 10 }}>
                    <input
                      className="input"
                      placeholder="Locație (Sinaia, Bâlea, Bușteni...)"
                      value={customLocation}
                      onChange={(e) => setCustomLocation(e.target.value)}
                    />
                    <div className="two-col-grid">
                      <input
                        className="input"
                        placeholder="Mijloc urcare"
                        value={customLiftName}
                        onChange={(e) => setCustomLiftName(e.target.value)}
                      />
                      <input
                        type="number"
                        className="input tabular"
                        placeholder="Cost RON"
                        value={customRon}
                        onChange={(e) => setCustomRon(Number(e.target.value))}
                      />
                    </div>
                    <label style={{ display: 'flex', alignItems: 'center', gap: 8, fontSize: 13 }}>
                      <input
                        type="checkbox"
                        checked={paidDirectly}
                        onChange={(e) => setPaidDirectly(e.target.checked)}
                      />
                      {t.paidDirectly}
                    </label>
                  </div>
                )}
              </div>

              <div>
                <div className="field-label">{t.selectPeople}</div>
                {[
                  ...(currentInstructor ? [currentInstructor] : []),
                  ...groupStudents,
                  ...bundle.participants.filter((p) => guestIds.includes(p.id)),
                ].map((person) => {
                  const checked = selectedPersonIds.includes(person.id);
                  const isGuest = guestIds.includes(person.id);
                  return (
                    <div
                      key={person.id}
                      className={`pwa-toggle-row ${checked ? 'checked' : ''}`}
                      onClick={() => togglePerson(person.id)}
                    >
                      <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                        <span style={{ fontWeight: 600 }}>
                          {person.firstName} {person.lastName}
                        </span>
                        {person.isInstructor && <span className="badge badge-spruce">Instructor</span>}
                        {isGuest && <span className="badge badge-sky">Guest</span>}
                      </div>
                      <span
                        style={{
                          width: 24,
                          height: 24,
                          borderRadius: 6,
                          display: 'inline-flex',
                          alignItems: 'center',
                          justifyContent: 'center',
                          background: checked ? 'var(--spruce-700)' : 'var(--surface-subtle)',
                          color: '#ffffff',
                        }}
                      >
                        {checked && <Check size={15} />}
                      </span>
                    </div>
                  );
                })}

                {/* Quick Guest Search (participant from another group, without moving them!) */}
                <div style={{ marginTop: 10 }}>
                  <label className="field-label" style={{ display: 'flex', alignItems: 'center', gap: 5 }}>
                    <UserPlus size={13} /> {t.addGuest}
                  </label>
                  <input
                    className="input"
                    placeholder={t.guestPlaceholder}
                    value={guestSearch}
                    onChange={(e) => setGuestSearch(e.target.value)}
                  />
                  {otherCampParticipants.length > 0 && (
                    <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap', marginTop: 6 }}>
                      {otherCampParticipants.slice(0, 6).map((gp) => (
                        <button
                          key={gp.id}
                          type="button"
                          className="btn btn-secondary btn-sm"
                          onClick={() => {
                            if (!guestIds.includes(gp.id)) setGuestIds((prev) => [...prev, gp.id]);
                            if (!selectedPersonIds.includes(gp.id)) {
                              setSelectedPersonIds((prev) => [...prev, gp.id]);
                            }
                            setGuestSearch('');
                          }}
                        >
                          + {gp.firstName} {gp.lastName} ({gp.currentGroupName ?? '—'})
                        </button>
                      ))}
                    </div>
                  )}
                </div>
              </div>

              {/* Optional Card Override */}
              {pricingMode === 'points' && bundle.cards.length > 0 && (
                <div>
                  <label className="field-label">{t.cardOverride}</label>
                  <select
                    className="select"
                    value={cardOverrideId}
                    onChange={(e) => setCardOverrideId(e.target.value)}
                  >
                    <option value="AUTO">{t.cardAuto}</option>
                    {bundle.cards.map((c) => (
                      <option key={c.id} value={c.id}>
                        {c.cardType} · {c.serialNumber} ({c.assignedInstructorName ?? 'Stoc'})
                      </option>
                    ))}
                  </select>
                </div>
              )}

              {/* Duplicate Warning Banner */}
              {dupWarningNames && (
                <div
                  style={{
                    background: 'var(--amber-100)',
                    color: 'var(--amber-700)',
                    padding: '10px 12px',
                    borderRadius: 'var(--radius-sm)',
                    fontSize: 13,
                  }}
                >
                  <div style={{ fontWeight: 700, display: 'flex', alignItems: 'center', gap: 6 }}>
                    <AlertTriangle size={15} /> {t.dupWarn}
                  </div>
                  <div style={{ marginTop: 4 }}>{dupWarningNames.join(', ')}</div>
                  <div style={{ display: 'flex', gap: 8, marginTop: 8 }}>
                    <button
                      type="button"
                      className="btn btn-secondary btn-sm"
                      onClick={() => setDupWarningNames(null)}
                    >
                      {t.cancel}
                    </button>
                    <button
                      type="button"
                      className="btn btn-primary btn-sm"
                      onClick={() => commitAddLifts(true)}
                    >
                      {t.confirmAnyway}
                    </button>
                  </div>
                </div>
              )}

              {!dupWarningNames && (
                <button
                  type="button"
                  className="btn btn-primary btn-lg"
                  disabled={selectedPersonIds.length === 0}
                  onClick={() => commitAddLifts(false)}
                >
                  {t.saveLift} ({selectedPersonIds.length})
                </button>
              )}
            </div>
          </div>
        </div>
      )}

      {/* Quick 1-Tap Alerts Modal */}
      {showAlerts && (
        <div className="overlay" onClick={() => setShowAlerts(false)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <div className="card-header">
              <h2 style={{ fontSize: 17 }}>{t.alerts}</h2>
              <button type="button" className="btn btn-ghost btn-sm" onClick={() => setShowAlerts(false)}>
                ✕
              </button>
            </div>
            <div className="card-body" style={{ display: 'grid', gap: 10 }}>
              <button
                type="button"
                className="btn btn-secondary btn-lg"
                onClick={() =>
                  handleSendAlert('lost_participant', 'Participant rătăcit — vă rog verificați la baza instalațiilor!')
                }
              >
                🔍 Participant rătăcit (Lost participant)
              </button>
              <button
                type="button"
                className="btn btn-secondary btn-lg"
                onClick={() =>
                  handleSendAlert('low_points', 'Am rămas fără puncte pe cartelă la turnichet — cine mă poate ajuta?')
                }
              >
                💳 Fără puncte pe cartelă (Out of points)
              </button>
              <button
                type="button"
                className="btn btn-secondary btn-lg"
                onClick={() =>
                  handleSendAlert('meetup', 'Întâlnire la locația mea (Cabana / baza pârtiei)')
                }
              >
                📍 Întâlnire la locația mea (Meetup)
              </button>
              <button
                type="button"
                className="btn btn-danger btn-lg"
                onClick={() =>
                  handleSendAlert('emergency', 'URGENȚĂ / Accidentare pe pârtie — am nevoie de suport!')
                }
              >
                🚑 Urgență / Accidentare (Emergency)
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Inspect & Edit Person's Lifts for Selected Day */}
      {inspectPerson && (
        <div className="overlay" onClick={() => setInspectPerson(null)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <div className="card-header">
              <div>
                <h3 style={{ fontSize: 16 }}>
                  {inspectPerson.firstName} {inspectPerson.lastName}
                </h3>
                <div style={{ fontSize: 12, color: 'var(--ink-500)' }}>{selectedDay}</div>
              </div>
              <button type="button" className="btn btn-ghost btn-sm" onClick={() => setInspectPerson(null)}>
                ✕
              </button>
            </div>
            <div className="card-body" style={{ display: 'grid', gap: 8 }}>
              {bundle.liftEvents
                .filter((e) => !e.deleted && e.personId === inspectPerson.id && e.day === selectedDay)
                .map((ev) => (
                  <div
                    key={ev.id}
                    style={{
                      display: 'flex',
                      justifyContent: 'space-between',
                      alignItems: 'center',
                      padding: '10px 12px',
                      background: 'var(--surface-canvas)',
                      borderRadius: 'var(--radius-sm)',
                    }}
                  >
                    <div>
                      <div style={{ fontWeight: 600 }}>{ev.liftName}</div>
                      <div style={{ fontSize: 11.5, color: 'var(--ink-500)' }}>
                        {ev.timestamp.slice(11, 16)} · {ev.locationName}
                        {ev.paidDirectlyByParticipant ? ' · Plătit direct' : ''}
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
                          onClick={() =>
                            repo.updateLiftEvent(
                              camp.id,
                              ev.id,
                              { deleted: true },
                              currentInstructor
                                ? `${currentInstructor.firstName} ${currentInstructor.lastName}`
                                : 'Instructor',
                            )
                          }
                        >
                          <Trash2 size={13} />
                        </button>
                      )}
                    </div>
                  </div>
                ))}
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
