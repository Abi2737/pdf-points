import { useMemo } from 'react';
import { AlertTriangle, Bell, CheckCircle2, History, Trash2 } from 'lucide-react';
import { findDuplicateLiftEvents } from '@pdf-points/shared';
import type { CampBundle } from '../../../data/repository';
import { useAppContext } from '../../../data/repositoryContext';

interface AuditDuplicatesTabProps {
  bundle: CampBundle;
}

export function AuditDuplicatesTab({ bundle }: AuditDuplicatesTabProps) {
  const { repo } = useAppContext();
  const { camp } = bundle;
  const isLocked = camp.status === 'locked' || camp.status === 'archived';

  const duplicates = useMemo(() => findDuplicateLiftEvents(bundle.liftEvents), [bundle.liftEvents]);
  const peopleMap = useMemo(
    () => new Map(bundle.participants.map((p) => [p.id, `${p.firstName} ${p.lastName}`])),
    [bundle.participants],
  );
  const eventsMap = useMemo(
    () => new Map(bundle.liftEvents.map((e) => [e.id, e])),
    [bundle.liftEvents],
  );

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
      {/* Duplicate Lift Warnings (<3 min) */}
      <div className="card">
        <div className="card-header">
          <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
            <AlertTriangle size={17} color="var(--amber-700)" />
            <h3 style={{ fontSize: 16 }}>
              Detectare automată dubluri urcări (&lt; 3 minute)
            </h3>
          </div>
          <span className={`badge ${duplicates.length > 0 ? 'badge-amber' : 'badge-emerald'}`}>
            {duplicates.length} alerte
          </span>
        </div>
        <div className="card-body">
          {duplicates.length === 0 ? (
            <p style={{ margin: 0, color: 'var(--ink-500)' }}>
              Nu există urcări suspecte de dublură (același participant la aceeași instalație în mai puțin de 3 minute).
            </p>
          ) : (
            <div style={{ display: 'grid', gap: 10 }}>
              {duplicates.map((d) => {
                const orig = eventsMap.get(d.originalEventId);
                const dup = eventsMap.get(d.duplicateEventId);
                return (
                  <div
                    key={`${d.originalEventId}-${d.duplicateEventId}`}
                    style={{
                      background: 'var(--amber-100)',
                      border: '1px solid rgba(161,84,7,0.28)',
                      borderRadius: 'var(--radius-md)',
                      padding: '12px 14px',
                      display: 'flex',
                      justifyContent: 'space-between',
                      alignItems: 'center',
                      gap: 12,
                      flexWrap: 'wrap',
                    }}
                  >
                    <div>
                      <div style={{ fontWeight: 700, color: 'var(--amber-700)' }}>
                        {peopleMap.get(d.personId) ?? d.personId} — {d.liftName} (la{' '}
                        {Math.round(d.diffMs / 1000)}s distanță)
                      </div>
                      <div style={{ fontSize: 12, color: 'var(--ink-700)', marginTop: 3 }}>
                        1) {orig?.day} {orig?.timestamp.slice(11, 16)} ({orig?.recordedByUid}) · 2){' '}
                        {dup?.day} {dup?.timestamp.slice(11, 16)} ({dup?.recordedByUid}
                        {dup?.isGuestLift ? ', Guest Lift' : ''})
                      </div>
                    </div>
                    {!isLocked && dup && (
                      <button
                        type="button"
                        className="btn btn-danger btn-sm"
                        onClick={() =>
                          repo.updateLiftEvent(camp.id, dup.id, { deleted: true }, 'Admin')
                        }
                      >
                        <Trash2 size={13} /> Șterge dublura
                      </button>
                    )}
                  </div>
                );
              })}
            </div>
          )}
        </div>
      </div>

      {/* Instructor 1-Tap Alerts */}
      <div className="card">
        <div className="card-header">
          <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
            <Bell size={17} color="var(--spruce-700)" />
            <h3 style={{ fontSize: 16 }}>Alerte 1-Tap de pe Pârtie</h3>
          </div>
          <span className="badge badge-spruce">
            {bundle.alerts.filter((a) => a.status === 'open').length} active
          </span>
        </div>
        <div className="card-body">
          {bundle.alerts.length === 0 ? (
            <p style={{ margin: 0, color: 'var(--ink-500)' }}>Nicio alertă primită de la instructori.</p>
          ) : (
            <div style={{ display: 'grid', gap: 8 }}>
              {bundle.alerts.map((al) => (
                <div
                  key={al.id}
                  style={{
                    border: '1px solid var(--border-subtle)',
                    borderRadius: 'var(--radius-md)',
                    padding: '10px 14px',
                    display: 'flex',
                    justifyContent: 'space-between',
                    alignItems: 'center',
                    gap: 10,
                    opacity: al.status === 'resolved' ? 0.6 : 1,
                  }}
                >
                  <div>
                    <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                      <span
                        className={`badge ${
                          al.type === 'emergency'
                            ? 'badge-crimson'
                            : al.type === 'lost_participant' || al.type === 'low_points'
                              ? 'badge-amber'
                              : 'badge-sky'
                        }`}
                      >
                        {al.type}
                      </span>
                      <strong>{al.createdByName}</strong>
                      <span style={{ fontSize: 11.5, color: 'var(--ink-400)' }}>
                        {al.createdAt.slice(0, 16).replace('T', ' ')}
                      </span>
                    </div>
                    <div style={{ marginTop: 4 }}>{al.message}</div>
                  </div>
                  {al.status === 'open' ? (
                    <button
                      type="button"
                      className="btn btn-secondary btn-sm"
                      onClick={() => repo.resolveAlert(camp.id, al.id)}
                    >
                      <CheckCircle2 size={13} /> Rezolvă
                    </button>
                  ) : (
                    <span className="badge badge-emerald">Rezolvat</span>
                  )}
                </div>
              ))}
            </div>
          )}
        </div>
      </div>

      {/* Audit Log */}
      <div className="card">
        <div className="card-header">
          <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
            <History size={17} color="var(--spruce-700)" />
            <h3 style={{ fontSize: 16 }}>Jurnal Audit (Modificări puncte, plăți, cartele)</h3>
          </div>
          <span className="badge badge-spruce">{bundle.auditLogs.length} înregistrări</span>
        </div>
        <div className="sheet-wrap" style={{ border: 'none', borderRadius: 0 }}>
          <table className="sheet-table">
            <thead>
              <tr>
                <th>Dată / Oră</th>
                <th>Utilizator</th>
                <th>Acțiune</th>
                <th>Entitate</th>
                <th>Detalii</th>
              </tr>
            </thead>
            <tbody>
              {bundle.auditLogs.slice(0, 50).map((log) => (
                <tr key={log.id}>
                  <td className="tabular" style={{ whiteSpace: 'nowrap', color: 'var(--ink-500)' }}>
                    {log.timestamp.slice(0, 19).replace('T', ' ')}
                  </td>
                  <td style={{ fontWeight: 600 }}>{log.actorName}</td>
                  <td>
                    <span className="badge badge-spruce">{log.action}</span>
                  </td>
                  <td style={{ color: 'var(--ink-500)' }}>
                    {log.entityType} ({log.entityId.slice(0, 12)})
                  </td>
                  <td style={{ fontSize: 12, color: 'var(--ink-500)', maxWidth: 320, overflow: 'hidden', textOverflow: 'ellipsis' }}>
                    {log.after ? JSON.stringify(log.after) : '—'}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}
