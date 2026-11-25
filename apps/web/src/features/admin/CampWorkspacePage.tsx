import { useEffect, useMemo, useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import {
  AlertTriangle,
  ArrowLeft,
  CreditCard,
  Download,
  FileSpreadsheet,
  Lock,
  Receipt,
  Unlock,
  Wallet,
} from 'lucide-react';
import {
  calculateCampFinancialReport,
  exportCampToExcelBuffer,
  findDuplicateLiftEvents,
} from '@pdf-points/shared';
import type { CampBundle } from '../../data/repository';
import { useAppContext } from '../../data/repositoryContext';
import { InfoTooltip } from '../../components/InfoTooltip';
import { SpreadsheetTab } from './tabs/SpreadsheetTab';
import { ReceptionCheckoutTab } from './tabs/ReceptionCheckoutTab';
import { CardsControlTab } from './tabs/CardsControlTab';
import { FinanceCashierTab } from './tabs/FinanceCashierTab';
import { AuditDuplicatesTab } from './tabs/AuditDuplicatesTab';

type AdminTab = 'spreadsheet' | 'checkout' | 'cards' | 'finance' | 'audit';

export function CampWorkspacePage() {
  const { campId } = useParams<{ campId: string }>();
  const { repo, version } = useAppContext();

  const [bundle, setBundle] = useState<CampBundle | null>(null);
  const [loading, setLoading] = useState(true);
  const [activeTab, setActiveTab] = useState<AdminTab>('spreadsheet');
  const [exporting, setExporting] = useState(false);

  useEffect(() => {
    if (!campId) return;
    void (async () => {
      const data = await repo.getCampBundle(campId);
      setBundle(data);
      setLoading(false);
    })();
  }, [campId, repo, version]);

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

  const duplicateCount = useMemo(
    () => (bundle ? findDuplicateLiftEvents(bundle.liftEvents).length : 0),
    [bundle],
  );

  const openAlertsCount = useMemo(
    () => (bundle ? bundle.alerts.filter((a) => a.status === 'open').length : 0),
    [bundle],
  );

  if (loading) {
    return (
      <div className="page-container">
        <p style={{ color: 'var(--ink-500)' }}>Se încarcă tabăra...</p>
      </div>
    );
  }

  if (!bundle || !report) {
    return (
      <div className="page-container">
        <p>Tabăra nu a fost găsită.</p>
        <Link to="/admin" className="btn btn-secondary">
          ← Înapoi la tabere
        </Link>
      </div>
    );
  }

  const { camp } = bundle;
  const isLocked = camp.status === 'locked' || camp.status === 'archived';

  const handleToggleLock = async () => {
    await repo.updateCamp(
      camp.id,
      { status: isLocked ? 'active' : 'locked' },
      'Admin',
    );
  };

  const handleExportExcel = async () => {
    setExporting(true);
    try {
      const bytes = await exportCampToExcelBuffer({
        camp: bundle.camp,
        participants: bundle.participants,
        liftEvents: bundle.liftEvents,
        payments: bundle.payments,
        cards: bundle.cards,
        cardTransactions: bundle.cardTransactions,
        expenses: bundle.expenses,
      });
      const copy = new Uint8Array(bytes.byteLength);
      copy.set(bytes);
      const blob = new Blob([copy.buffer], {
        type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `${camp.name.replace(/[^a-zA-Z0-9_-]+/g, '_')}.xlsx`;
      a.click();
      URL.revokeObjectURL(url);
    } finally {
      setExporting(false);
    }
  };

  return (
    <div className="page-container">
      {/* Header */}
      <div
        style={{
          display: 'flex',
          alignItems: 'flex-start',
          justifyContent: 'space-between',
          gap: 16,
          flexWrap: 'wrap',
          marginBottom: 18,
        }}
      >
        <div>
          <Link
            to="/admin"
            style={{
              display: 'inline-flex',
              alignItems: 'center',
              gap: 5,
              fontSize: 12.5,
              color: 'var(--ink-500)',
              textDecoration: 'none',
              marginBottom: 6,
            }}
          >
            <ArrowLeft size={13} /> Toate taberele
          </Link>
          <div style={{ display: 'flex', alignItems: 'center', gap: 10, flexWrap: 'wrap' }}>
            <h1 style={{ fontSize: 24, fontWeight: 800 }}>{camp.name}</h1>
            <span className="badge badge-spruce">Cod instructori: {camp.joinCode}</span>
            {isLocked && (
              <span className="badge badge-amber">
                <Lock size={11} /> Blocată (editare oprită)
              </span>
            )}
          </div>
        </div>

        <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
          <button
            type="button"
            className="btn btn-secondary"
            disabled={exporting}
            onClick={handleExportExcel}
          >
            <Download size={15} />
            {exporting ? 'Se generează...' : 'Exportă Excel (.xlsx)'}
          </button>
          <button
            type="button"
            className={`btn ${isLocked ? 'btn-secondary' : 'btn-danger'}`}
            onClick={handleToggleLock}
          >
            {isLocked ? <Unlock size={15} /> : <Lock size={15} />}
            {isLocked ? 'Deblochează tabăra' : 'Blochează tabăra'}
          </button>
        </div>
      </div>

      {/* KPI Summary Strip with ℹ️ Formula Tooltips */}
      <div className="kpi-grid" style={{ marginBottom: 18 }}>
        <div className="kpi-box">
          <div className="kpi-label">
            <span>Total facturat</span>
            <InfoTooltip
              title="Total facturat participanților"
              formula={`Puncte A (${report.totals.participantPointsAdult}) × ${report.pricing.fixedPointPriceAdultRounded} + Puncte C (${report.totals.participantPointsChild}) × ${report.pricing.fixedPointPriceChildRounded}`}
              lines={[
                'Include rotunjirea ROUNDUP per participant + eventualele urcări Ski de Tură plătite prin tabără.',
              ]}
            />
          </div>
          <div className="kpi-value tabular">{report.totals.totalBilledRon} RON</div>
          <div className="kpi-sub tabular">
            {report.totals.participantPointsAdult + report.totals.participantPointsChild} pct participanți · {report.totals.instructorPoints} pct instructori
          </div>
        </div>

        <div className="kpi-box">
          <div className="kpi-label">
            <span>Încasat &amp; Decontare</span>
            <InfoTooltip
              title="Încasat total (Avans + Plăți/Restituiri)"
              formula={`${report.totals.totalDepositsRon} avans + ${report.totals.totalAdditionalPaymentsRon} plăți/restituiri = ${report.totals.totalCollectedRon} RON`}
              lines={[
                `Cash: ${report.cashier.collectedCashRon} RON`,
                `Card / Revolut / Transfer: ${report.cashier.collectedNonCashRon} RON`,
              ]}
            />
          </div>
          <div className="kpi-value tabular">{report.totals.totalCollectedRon} RON</div>
          <div className="kpi-sub tabular">
            {report.totals.settledCount}/{report.participants.length} decontați · Sold: {report.totals.totalBalanceRon} RON
          </div>
        </div>

        <div className="kpi-box">
          <div className="kpi-label">
            <span>Control Puncte (A / C)</span>
            <InfoTooltip
              title="Reconciliere Puncte Cartele"
              formula={`Adult diff: ${report.pointsControl.adult.excessOrMissingPoints} pct | Copii diff: ${report.pointsControl.child.excessOrMissingPoints} pct`}
              lines={[
                `Valoare diferență puncte: ${report.moneyBalance.valueExcessOrMissingPointsRon.toFixed(2)} RON`,
              ]}
            />
          </div>
          <div className="kpi-value tabular">
            {report.pointsControl.adult.excessOrMissingPoints >= 0 ? '+' : ''}
            {report.pointsControl.adult.excessOrMissingPoints} /{' '}
            {report.pointsControl.child.excessOrMissingPoints >= 0 ? '+' : ''}
            {report.pointsControl.child.excessOrMissingPoints} pct
          </div>
          <div className="kpi-sub tabular">
            Valoare: {report.moneyBalance.valueExcessOrMissingPointsRon.toFixed(2)} RON
          </div>
        </div>

        <div className="kpi-box">
          <div className="kpi-label">
            <span>Money Balance</span>
            <InfoTooltip
              title="Rezultat Financiar Net Tabără"
              formula={`${report.moneyBalance.amountCollectedRon} − ${report.moneyBalance.amountSpentParticipantsRealRon.toFixed(1)} − ${report.moneyBalance.amountSpentInstructorsRealRon.toFixed(1)} − ${report.moneyBalance.totalExpensesRon} + ${report.moneyBalance.valueExcessOrMissingPointsRon.toFixed(1)}`}
              lines={[
                'Surplus/deficit real după costul redus 20% al cartelelor (participanți + instructori) și cheltuielile taberei.',
              ]}
            />
          </div>
          <div
            className="kpi-value tabular"
            style={{
              color:
                report.moneyBalance.amountRemainingRon >= 0
                  ? 'var(--emerald-700)'
                  : 'var(--crimson-700)',
            }}
          >
            {report.moneyBalance.amountRemainingRon >= 0 ? '+' : ''}
            {report.moneyBalance.amountRemainingRon.toFixed(0)} RON
          </div>
          <div className="kpi-sub tabular">
            Cheltuieli: {report.moneyBalance.totalExpensesRon} RON
          </div>
        </div>
      </div>

      {/* Tabs Bar */}
      <div className="tabs-bar" role="tablist">
        <button
          type="button"
          role="tab"
          aria-selected={activeTab === 'spreadsheet'}
          className={`tab-btn ${activeTab === 'spreadsheet' ? 'active' : ''}`}
          onClick={() => setActiveTab('spreadsheet')}
        >
          <FileSpreadsheet size={15} />
          Participanți &amp; Puncte
        </button>
        <button
          type="button"
          role="tab"
          aria-selected={activeTab === 'checkout'}
          className={`tab-btn ${activeTab === 'checkout' ? 'active' : ''}`}
          onClick={() => setActiveTab('checkout')}
        >
          <Receipt size={15} />
          Recepție Check-out
          {report.totals.unsettledCount > 0 && (
            <span className="badge badge-crimson">{report.totals.unsettledCount}</span>
          )}
        </button>
        <button
          type="button"
          role="tab"
          aria-selected={activeTab === 'cards'}
          className={`tab-btn ${activeTab === 'cards' ? 'active' : ''}`}
          onClick={() => setActiveTab('cards')}
        >
          <CreditCard size={15} />
          Cartele &amp; Control Puncte
        </button>
        <button
          type="button"
          role="tab"
          aria-selected={activeTab === 'finance'}
          className={`tab-btn ${activeTab === 'finance' ? 'active' : ''}`}
          onClick={() => setActiveTab('finance')}
        >
          <Wallet size={15} />
          Cheltuieli &amp; Casierie
        </button>
        <button
          type="button"
          role="tab"
          aria-selected={activeTab === 'audit'}
          className={`tab-btn ${activeTab === 'audit' ? 'active' : ''}`}
          onClick={() => setActiveTab('audit')}
        >
          <AlertTriangle size={15} />
          Dubluri, Alerte &amp; Audit
          {duplicateCount + openAlertsCount > 0 && (
            <span className="badge badge-amber">{duplicateCount + openAlertsCount}</span>
          )}
        </button>
      </div>

      {/* Tab Content */}
      {activeTab === 'spreadsheet' && <SpreadsheetTab bundle={bundle} report={report} />}
      {activeTab === 'checkout' && <ReceptionCheckoutTab bundle={bundle} report={report} />}
      {activeTab === 'cards' && <CardsControlTab bundle={bundle} report={report} />}
      {activeTab === 'finance' && <FinanceCashierTab bundle={bundle} report={report} />}
      {activeTab === 'audit' && <AuditDuplicatesTab bundle={bundle} />}
    </div>
  );
}
