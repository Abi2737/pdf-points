import ExcelJS from 'exceljs';
import { calculateCampFinancialReport } from './calculations.js';
import {
  DEFAULT_PRICING_2024,
  POIANA_BRASOV_DEFAULT_LIFTS,
  POIANA_BRASOV_LOCATION_NAME,
} from './constants.js';
import type {
  Camp,
  CampExpense,
  CampPricingConfig,
  CampType,
  CardTransaction,
  CashierState,
  LiftEvent,
  Participant,
  Payment,
  PricingCategory,
  SkiCard,
} from './types.js';

export interface ImportedCampData {
  campName: string;
  campType: CampType;
  pricingCategory: PricingCategory;
  skiDays: string[];
  joinCode: string;
  pricing: CampPricingConfig;
  cashier: CashierState;
  participants: Participant[];
  liftEvents: LiftEvent[];
  payments: Payment[];
  cards: SkiCard[];
  cardTransactions: CardTransaction[];
  expenses: CampExpense[];
}

function cellPrimitive(value: ExcelJS.CellValue): string | number | Date | null {
  if (value === null || value === undefined) return null;
  if (value instanceof Date) return value;
  if (typeof value === 'string' || typeof value === 'number') return value;
  if (typeof value === 'boolean') return value ? 1 : 0;
  if (typeof value === 'object') {
    if ('result' in value && value.result !== undefined) {
      return cellPrimitive(value.result as ExcelJS.CellValue);
    }
    if ('richText' in value && Array.isArray(value.richText)) {
      return value.richText.map((r) => r.text).join('');
    }
    if ('text' in value && typeof value.text === 'string') {
      return value.text;
    }
  }
  return String(value);
}

function cellText(ws: ExcelJS.Worksheet, row: number, col: number): string {
  const v = cellPrimitive(ws.getRow(row).getCell(col).value);
  if (v === null) return '';
  if (v instanceof Date) return v.toISOString().slice(0, 10);
  return String(v).trim();
}

function cellNumber(ws: ExcelJS.Worksheet, row: number, col: number): number {
  const v = cellPrimitive(ws.getRow(row).getCell(col).value);
  if (typeof v === 'number' && Number.isFinite(v)) return v;
  if (typeof v === 'string') {
    const cleaned = v.replace(/,/g, '.').trim();
    const parsed = Number(cleaned);
    if (Number.isFinite(parsed)) return parsed;
  }
  return 0;
}

const MONTH_MAP: Record<string, number> = {
  jan: 1, ian: 1,
  feb: 2,
  mar: 3,
  apr: 4,
  may: 5, mai: 5,
  jun: 6, iun: 6,
  jul: 7, iul: 7,
  aug: 8,
  sep: 9,
  oct: 10,
  nov: 11,
  dec: 12,
};

function parseDayHeader(raw: string | number | Date | null, fallbackYear: number): string | null {
  if (raw === null) return null;
  if (raw instanceof Date && !Number.isNaN(raw.getTime())) {
    const y = raw.getUTCFullYear();
    const m = String(raw.getUTCMonth() + 1).padStart(2, '0');
    const d = String(raw.getUTCDate()).padStart(2, '0');
    return `${y}-${m}-${d}`;
  }
  const s = String(raw).trim();
  if (!s) return null;

  // ISO YYYY-MM-DD
  if (/^\d{4}-\d{2}-\d{2}$/.test(s)) return s;

  // DD.MM.YYYY
  const dotMatch = s.match(/^(\d{1,2})\.(\d{1,2})\.(\d{4})$/);
  if (dotMatch) {
    return `${dotMatch[3]}-${dotMatch[2].padStart(2, '0')}-${dotMatch[1].padStart(2, '0')}`;
  }

  // DD-Mon or DD_Mon (e.g. 04-Jan, 14_Feb)
  const dmMatch = s.match(/^(\d{1,2})[-_\s]([a-zA-Z]{3,})/);
  if (dmMatch) {
    const day = Number(dmMatch[1]);
    const mon = MONTH_MAP[dmMatch[2].slice(0, 3).toLowerCase()];
    if (mon && day >= 1 && day <= 31) {
      return `${fallbackYear}-${String(mon).padStart(2, '0')}-${String(day).padStart(2, '0')}`;
    }
  }

  return null;
}

function findCellCoords(
  ws: ExcelJS.Worksheet,
  matcher: (text: string) => boolean,
  startRow = 1,
  endRow = ws.rowCount,
  startCol = 1,
  endCol = Math.max(ws.columnCount, 30),
): { row: number; col: number } | null {
  for (let r = startRow; r <= endRow; r++) {
    for (let c = startCol; c <= endCol; c++) {
      const txt = cellText(ws, r, c);
      if (txt && matcher(txt)) {
        return { row: r, col: c };
      }
    }
  }
  return null;
}

function inferCampType(name: string, pricingCategory: PricingCategory): CampType {
  const lower = name.toLowerCase();
  if (pricingCategory === 'C' || lower.includes('copii') || lower.includes('kids')) {
    return 'kids';
  }
  if (lower.includes('tura') || lower.includes('tour')) return 'ski_touring';
  if (lower.includes('snowboard') || lower.includes('sb')) return 'adult_snowboard';
  if (lower.includes('adolescent')) return 'adolescents';
  return 'adult_ski';
}

/**
 * Parses an official PdF Points Excel file (04-Points-Chart-*.xlsx) into normalized v2 structures.
 */
export async function importCampFromExcel(
  buffer: ArrayBuffer | Uint8Array | Buffer,
): Promise<ImportedCampData> {
  const wb = new ExcelJS.Workbook();
  await wb.xlsx.load(buffer as unknown as ArrayBuffer);

  const pointsSheet = wb.getWorksheet('Points');
  if (!pointsSheet) {
    throw new Error("Nu am găsit sheet-ul 'Points' în fișierul Excel.");
  }

  const campName = cellText(pointsSheet, 1, 2) || 'Tabără fără nume';
  const yearMatch = campName.match(/\b(20\d{2})\b/);
  const fallbackYear = yearMatch ? Number(yearMatch[1]) : new Date().getFullYear();

  // Read password from Data sheet if present
  let joinCode = 'pdfiarna';
  const dataSheet = wb.getWorksheet('Data');
  if (dataSheet) {
    const pwCell = findCellCoords(dataSheet, (t) => t.toLowerCase() === 'password', 1, 10, 1, 10);
    if (pwCell) {
      const candidate = cellText(dataSheet, pwCell.row, pwCell.col + 1);
      if (candidate) joinCode = candidate;
    }
  }

  // Locate header row (First Name / Last Name)
  const firstNameHeader = findCellCoords(
    pointsSheet,
    (t) => t.toLowerCase() === 'first name',
    1,
    15,
    1,
    10,
  );
  const lastNameHeader = findCellCoords(
    pointsSheet,
    (t) => t.toLowerCase() === 'last name',
    1,
    15,
    1,
    10,
  );
  if (!firstNameHeader || !lastNameHeader) {
    throw new Error("Nu am găsit coloanele 'Last Name' și 'First Name' în sheet-ul 'Points'.");
  }

  const headerRow = firstNameHeader.row;
  const groupHeader = findCellCoords(
    pointsSheet,
    (t) => t.toLowerCase() === 'group',
    headerRow,
    headerRow,
    1,
    10,
  );
  const totalHeader = findCellCoords(
    pointsSheet,
    (t) => t.toLowerCase() === 'total',
    headerRow,
    headerRow,
    firstNameHeader.col + 1,
    20,
  );
  const depositHeader = findCellCoords(
    pointsSheet,
    (t) => t.toLowerCase() === 'deposit',
    headerRow,
    headerRow,
    firstNameHeader.col + 1,
    20,
  );
  const balanceHeader = findCellCoords(
    pointsSheet,
    (t) => t.toLowerCase() === 'balance',
    headerRow,
    headerRow,
    firstNameHeader.col + 1,
    20,
  );
  const commentHeader = findCellCoords(
    pointsSheet,
    (t) => t.toLowerCase().startsWith('coment') || t.toLowerCase().startsWith('comment'),
    headerRow,
    headerRow,
    firstNameHeader.col + 1,
    20,
  );

  if (!totalHeader) {
    throw new Error("Nu am găsit coloana 'Total' în antetul tabelului de participanți.");
  }

  // Extract ski day columns between First Name and Total
  const dayColumns: { col: number; day: string }[] = [];
  for (let c = firstNameHeader.col + 1; c < totalHeader.col; c++) {
    const rawVal = cellPrimitive(pointsSheet.getRow(headerRow).getCell(c).value);
    const parsedDay = parseDayHeader(rawVal, fallbackYear) ?? `${fallbackYear}-01-0${c - firstNameHeader.col}`;
    dayColumns.push({ col: c, day: parsedDay });
  }
  const skiDays = dayColumns.map((d) => d.day);

  // Payment day columns between Deposit and Balance
  const paymentColumns: { col: number; day: string }[] = [];
  if (depositHeader && balanceHeader) {
    for (let c = depositHeader.col + 1; c < balanceHeader.col; c++) {
      const idx = c - depositHeader.col - 1;
      paymentColumns.push({ col: c, day: skiDays[idx] ?? skiDays[skiDays.length - 1] ?? `${fallbackYear}-01-01` });
    }
  }

  // Locate Instructors separator row
  const instructorsRowCell = findCellCoords(
    pointsSheet,
    (t) => {
      const l = t.toLowerCase();
      return l === 'ski & sb instructors' || l === 'ski instructors';
    },
    headerRow + 1,
    pointsSheet.rowCount,
    1,
    5,
  );
  const participantsEndRow = instructorsRowCell ? instructorsRowCell.row - 1 : pointsSheet.rowCount;

  // Pricing category (Tip tabara) & pricing values
  let pricingCategory: PricingCategory = 'A';
  const tipLabel = findCellCoords(
    pointsSheet,
    (t) => t.toLowerCase().includes('tip tabara'),
    participantsEndRow,
    pointsSheet.rowCount,
    1,
    15,
  );
  if (tipLabel) {
    const rawCat = cellText(pointsSheet, tipLabel.row, tipLabel.col + 1).toUpperCase();
    if (rawCat === 'C') pricingCategory = 'C';
  }

  const pricing: CampPricingConfig = { ...DEFAULT_PRICING_2024 };
  const fixedAdultLabel = findCellCoords(
    pointsSheet,
    (t) => t.toLowerCase().includes('price per point fixed (adults)'),
    participantsEndRow,
    pointsSheet.rowCount,
    1,
    15,
  );
  if (fixedAdultLabel) {
    const v = cellNumber(pointsSheet, fixedAdultLabel.row, fixedAdultLabel.col + 1);
    if (v > 0) pricing.fixedPointPriceAdult = v;
  }
  const fixedChildLabel = findCellCoords(
    pointsSheet,
    (t) => t.toLowerCase().includes('price per point fixed (children)'),
    participantsEndRow,
    pointsSheet.rowCount,
    1,
    15,
  );
  if (fixedChildLabel) {
    const v = cellNumber(pointsSheet, fixedChildLabel.row, fixedChildLabel.col + 1);
    if (v > 0) pricing.fixedPointPriceChild = v;
  }

  const officialLabel = findCellCoords(
    pointsSheet,
    (t) => t.toLowerCase().includes('offical price') || t.toLowerCase().includes('official price'),
    participantsEndRow,
    pointsSheet.rowCount,
    1,
    6,
  );
  if (officialLabel) {
    const adultPts = cellNumber(pointsSheet, officialLabel.row + 1, 4);
    const adultPrice = cellNumber(pointsSheet, officialLabel.row + 2, 4);
    const childPts = cellNumber(pointsSheet, officialLabel.row + 4, 4);
    const childPrice = cellNumber(pointsSheet, officialLabel.row + 5, 4);
    if (adultPts > 0) pricing.officialCardPointsAdult = adultPts;
    if (adultPrice > 0) pricing.officialCardPriceAdult = adultPrice;
    if (childPts > 0) pricing.officialCardPointsChild = childPts;
    if (childPrice > 0) pricing.officialCardPriceChild = childPrice;
  }

  const participants: Participant[] = [];
  const liftEvents: LiftEvent[] = [];
  const payments: Payment[] = [];
  const nowIso = new Date().toISOString();

  // Parse participants
  let sortOrder = 1;
  for (let r = headerRow + 1; r <= participantsEndRow; r++) {
    const lastName = cellText(pointsSheet, r, lastNameHeader.col);
    const firstName = cellText(pointsSheet, r, firstNameHeader.col);
    if (!firstName && !lastName) continue;

    const groupName = groupHeader ? cellText(pointsSheet, r, groupHeader.col) || null : null;
    const deposit = depositHeader ? cellNumber(pointsSheet, r, depositHeader.col) : 0;
    const comment = commentHeader ? cellText(pointsSheet, r, commentHeader.col) || null : null;
    const balanceVal = balanceHeader ? cellNumber(pointsSheet, r, balanceHeader.col) : 0;

    // Detect per-participant pricing tier override (e.g. Adulti 4 row 4 real_adult $J$84, Adolescenti row 49 real_child $J$86)
    let pricingCategoryOverride: PricingCategory | null = null;
    let pricingTierOverride: 'fixed_adult' | 'fixed_child' | 'real_adult' | 'real_child' | null = null;
    const totalCellVal = pointsSheet.getRow(r).getCell(totalHeader.col).value;
    if (
      totalCellVal &&
      typeof totalCellVal === 'object' &&
      'formula' in totalCellVal &&
      typeof totalCellVal.formula === 'string'
    ) {
      const f = totalCellVal.formula;
      if (pricingCategory === 'A' && f.includes('$J$84') && !f.includes('$J$83')) {
        pricingTierOverride = 'real_adult';
      } else if (pricingCategory === 'A' && f.includes('$J$86') && !f.includes('IF(')) {
        pricingCategoryOverride = 'C';
        pricingTierOverride = 'real_child';
      } else if (pricingCategory === 'A' && f.includes('$J$85') && !f.includes('IF(')) {
        pricingCategoryOverride = 'C';
        pricingTierOverride = 'fixed_child';
      }
    }

    const isDonationRow =
      comment !== null && comment.toLowerCase().includes('donat') && balanceVal > 0;

    const personId = `p-${String(sortOrder).padStart(3, '0')}`;
    participants.push({
      id: personId,
      sortOrder,
      firstName,
      lastName,
      currentGroupName: groupName,
      pricingCategoryOverride,
      pricingTierOverride,
      isInstructor: false,
      deposit,
      donationRon: isDonationRow ? balanceVal : 0,
      settlementStatus:
        (balanceVal === 0 && deposit > 0) || isDonationRow ? 'settled' : 'unsettled',
      comment,
    });

    // Convert daily points into excel_import LiftEvents
    for (const { col, day } of dayColumns) {
      const pts = cellNumber(pointsSheet, r, col);
      if (pts > 0) {
        liftEvents.push({
          id: `imp-${personId}-${day}`,
          day,
          timestamp: `${day}T16:00:00.000Z`,
          personId,
          personIsInstructor: false,
          recordedByUid: 'excel-import',
          isGuestLift: false,
          pricingMode: 'points',
          liftId: 'excel-daily-import',
          liftName: 'Import Excel (total zi)',
          liftType: 'other',
          locationName: POIANA_BRASOV_LOCATION_NAME,
          points: pts,
          directCostRon: 0,
          paidDirectlyByParticipant: false,
          cardType: pricingCategoryOverride ?? pricingCategory,
          source: 'excel_import',
          createdAt: nowIso,
        });
      }
    }

    // Parse daily payments / refunds
    for (const { col, day } of paymentColumns) {
      const amt = cellNumber(pointsSheet, r, col);
      if (amt !== 0) {
        payments.push({
          id: `pay-${personId}-${day}-${col}`,
          participantId: personId,
          day,
          amountRon: amt,
          kind: amt < 0 ? 'refund' : 'daily_payment',
          method: 'cash',
          createdByUid: 'excel-import',
          createdAt: nowIso,
        });
      }
    }

    sortOrder += 1;
  }

  // Parse instructors underneath separator row (stop at first blank row)
  if (instructorsRowCell) {
    let instrIdx = 1;
    for (let r = instructorsRowCell.row + 1; r <= Math.min(instructorsRowCell.row + 20, pointsSheet.rowCount); r++) {
      const lastName = cellText(pointsSheet, r, lastNameHeader.col);
      const firstName = cellText(pointsSheet, r, firstNameHeader.col);
      if (!firstName && !lastName) break;

      const instrId = `i-${String(instrIdx).padStart(2, '0')}`;
      participants.push({
        id: instrId,
        sortOrder: 1000 + instrIdx,
        firstName,
        lastName,
        isInstructor: true,
        deposit: 0,
        settlementStatus: 'settled',
      });

      for (const { col, day } of dayColumns) {
        const pts = cellNumber(pointsSheet, r, col);
        if (pts > 0) {
          liftEvents.push({
            id: `imp-${instrId}-${day}`,
            day,
            timestamp: `${day}T16:00:00.000Z`,
            personId: instrId,
            personIsInstructor: true,
            recordedByUid: 'excel-import',
            isGuestLift: false,
            pricingMode: 'points',
            liftId: 'excel-daily-import',
            liftName: 'Import Excel (total zi)',
            liftType: 'other',
            locationName: POIANA_BRASOV_LOCATION_NAME,
            points: pts,
            directCostRon: 0,
            paidDirectlyByParticipant: false,
            cardType: 'A',
            source: 'excel_import',
            createdAt: nowIso,
          });
        }
      }
      instrIdx += 1;
    }
  }

  // Parse Cards bought (R4:V9) & Cards introduced (R15:V27)
  const cardTransactions: CardTransaction[] = [];
  const boughtHeader = findCellCoords(pointsSheet, (t) => t.toLowerCase() === 'cards bought', 1, 10, 15, 25);
  if (boughtHeader) {
    for (let r = boughtHeader.row + 3; r <= boughtHeader.row + 8; r++) {
      const cat = cellText(pointsSheet, r, boughtHeader.col - 1).toUpperCase();
      if (cat !== 'A' && cat !== 'C') continue;
      const count = cellNumber(pointsSheet, r, boughtHeader.col + 1);
      const sumPts = cellNumber(pointsSheet, r, boughtHeader.col + 2);
      const ron = cellNumber(pointsSheet, r, boughtHeader.col + 3);
      if (count > 0 || sumPts > 0 || ron > 0) {
        cardTransactions.push({
          id: `tx-bought-${r}`,
          kind: 'bought',
          cardType: cat,
          date: parseDayHeader(cellText(pointsSheet, r, boughtHeader.col), fallbackYear) ?? skiDays[0] ?? `${fallbackYear}-01-01`,
          cardCount: count,
          pointsPerCard: count > 0 ? Math.round(sumPts / count) : 240,
          totalPoints: sumPts,
          costRon: ron,
        });
      }
    }
  }

  const introHeader = findCellCoords(pointsSheet, (t) => t.toLowerCase() === 'cards introduced', 10, 20, 15, 25);
  if (introHeader) {
    for (let r = introHeader.row + 2; r <= introHeader.row + 14; r++) {
      const cat = cellText(pointsSheet, r, introHeader.col - 1).toUpperCase();
      if (cat !== 'A' && cat !== 'C') continue;
      const count = cellNumber(pointsSheet, r, introHeader.col + 1);
      const sumPts = cellNumber(pointsSheet, r, introHeader.col + 2);
      const comment = cellText(pointsSheet, r, introHeader.col + 3) || null;
      if (count > 0 || sumPts > 0) {
        cardTransactions.push({
          id: `tx-intro-${r}`,
          kind: 'introduced',
          cardType: cat,
          date: parseDayHeader(cellText(pointsSheet, r, introHeader.col), fallbackYear) ?? skiDays[0] ?? `${fallbackYear}-01-01`,
          cardCount: count,
          pointsPerCard: count > 0 ? Math.round(sumPts / count) : 240,
          totalPoints: sumPts,
          costRon: 0,
          comment,
        });
      }
    }
  }

  // Parse Inventory points (Physical cards R35:V68)
  const cards: SkiCard[] = [];
  const invHeader = findCellCoords(pointsSheet, (t) => t.toLowerCase() === 'serial nr.', 25, 45, 15, 25);
  if (invHeader) {
    for (let r = invHeader.row + 1; r <= invHeader.row + 34; r++) {
      const cat = cellText(pointsSheet, r, invHeader.col - 1).toUpperCase();
      const serial = cellText(pointsSheet, r, invHeader.col);
      if ((cat !== 'A' && cat !== 'C') || !serial) continue;
      const beforePts = cellNumber(pointsSheet, r, invHeader.col + 1);
      const afterRaw = cellPrimitive(pointsSheet.getRow(r).getCell(invHeader.col + 2).value);
      const afterPts = afterRaw !== null && afterRaw !== '' ? cellNumber(pointsSheet, r, invHeader.col + 2) : null;
      const owner = cellText(pointsSheet, r, invHeader.col + 3) || null;
      cards.push({
        id: `card-${r}`,
        serialNumber: serial,
        cardType: cat,
        assignedInstructorName: owner,
        pointsBeforeCamp: beforePts,
        pointsLoadedInCamp: 0,
        pointsAfterCampReal: afterPts,
        status: afterPts === 0 ? 'depleted' : 'active',
      });
    }
  }

  // Parse Other Expenses (X4:Z27) & Private Cars (X43:Z47)
  const expenses: CampExpense[] = [];
  const otherExpHeader = findCellCoords(pointsSheet, (t) => t.toLowerCase().startsWith('other expenses'), 1, 5, 20, 28);
  if (otherExpHeader) {
    for (let r = otherExpHeader.row + 3; r <= otherExpHeader.row + 26; r++) {
      const reason = cellText(pointsSheet, r, otherExpHeader.col + 1);
      const ron = cellNumber(pointsSheet, r, otherExpHeader.col + 2);
      if (!reason && ron === 0) continue;
      if (reason.toLowerCase() === 'total') break;
      expenses.push({
        id: `exp-other-${r}`,
        kind: 'other',
        date: parseDayHeader(cellText(pointsSheet, r, otherExpHeader.col), fallbackYear) ?? skiDays[0] ?? `${fallbackYear}-01-01`,
        reason: reason || 'Cheltuială',
        amountRon: ron,
      });
    }
  }

  const carHeader = findCellCoords(pointsSheet, (t) => t.toLowerCase().includes('transportation private cars'), 30, 50, 20, 28);
  if (carHeader) {
    const ratePerKm = cellNumber(pointsSheet, carHeader.row + 1, carHeader.col + 2) || 1.5;
    for (let r = carHeader.row + 4; r <= carHeader.row + 12; r++) {
      const driver = cellText(pointsSheet, r, carHeader.col);
      if (driver.toLowerCase() === 'total') break;
      const km = cellNumber(pointsSheet, r, carHeader.col + 1);
      const lei = cellNumber(pointsSheet, r, carHeader.col + 2);
      if (!driver && km === 0 && lei === 0) continue;
      expenses.push({
        id: `exp-car-${r}`,
        kind: 'private_car',
        date: skiDays[skiDays.length - 1] ?? `${fallbackYear}-01-01`,
        reason: `Transport auto ${driver}`,
        driverName: driver,
        km,
        ratePerKm,
        amountRon: lei || km * ratePerKm,
      });
    }
  }

  // Parse Cashier
  const cashier: CashierState = { openingBalance: 0, realCashCounted: null };
  const openCashCell = findCellCoords(pointsSheet, (t) => t.toLowerCase().includes('cash opening balance'), participantsEndRow, pointsSheet.rowCount, 8, 16);
  if (openCashCell) {
    cashier.openingBalance = cellNumber(pointsSheet, openCashCell.row, openCashCell.col + 2);
  }
  const realCashCell = findCellCoords(pointsSheet, (t) => t.toLowerCase() === 'real cash', participantsEndRow, pointsSheet.rowCount, 8, 16);
  if (realCashCell) {
    const raw = cellPrimitive(pointsSheet.getRow(realCashCell.row).getCell(realCashCell.col + 2).value);
    if (raw !== null && raw !== '') {
      cashier.realCashCounted = cellNumber(pointsSheet, realCashCell.row, realCashCell.col + 2);
    }
  }

  return {
    campName,
    campType: inferCampType(campName, pricingCategory),
    pricingCategory,
    skiDays,
    joinCode,
    pricing,
    cashier,
    participants,
    liftEvents,
    payments,
    cards,
    cardTransactions,
    expenses,
  };
}

export interface ExportCampInput {
  camp: Camp;
  participants: Participant[];
  liftEvents: LiftEvent[];
  payments: Payment[];
  cards: SkiCard[];
  cardTransactions: CardTransaction[];
  expenses: CampExpense[];
}

function colLetter(colIndex: number): string {
  let letter = '';
  let n = colIndex;
  while (n > 0) {
    const rem = (n - 1) % 26;
    letter = String.fromCharCode(65 + rem) + letter;
    n = Math.floor((n - 1) / 26);
  }
  return letter;
}

/**
 * Exports a camp to a styled .xlsx workbook with live Excel formulas matching
 * the PdF Points official structure (Points sheet + Summary/Control/Cashier).
 */
export async function exportCampToExcelBuffer(input: ExportCampInput): Promise<Uint8Array> {
  const { camp, participants, liftEvents, payments, cards, cardTransactions, expenses } = input;
  const report = calculateCampFinancialReport({
    camp,
    participants,
    liftEvents,
    payments,
    cards,
    cardTransactions,
    expenses,
  });

  const wb = new ExcelJS.Workbook();
  wb.creator = 'PdF Points v2';
  wb.created = new Date();

  const ws = wb.addWorksheet('Points');
  ws.getCell('B1').value = camp.name;
  ws.getCell('B1').font = { bold: true, size: 14 };

  const days = camp.skiDays;
  const firstDayCol = 5; // E
  const lastDayCol = firstDayCol + days.length - 1;
  const totalCol = lastDayCol + 1;
  const depositCol = totalCol + 1;
  const firstPayCol = depositCol + 1;
  const lastPayCol = firstPayCol + days.length - 1;
  const balanceCol = lastPayCol + 1;
  const commentCol = balanceCol + 1;

  // Header row (Row 3)
  const headers: [number, string][] = [
    [2, 'Group'],
    [3, 'Last Name'],
    [4, 'First name'],
    ...days.map((d, i): [number, string] => [firstDayCol + i, d]),
    [totalCol, 'Total'],
    [depositCol, 'Deposit'],
    ...days.map((d, i): [number, string] => [firstPayCol + i, `${d} pay`]),
    [balanceCol, 'Balance'],
    [commentCol, 'Comentar'],
  ];

  for (const [c, label] of headers) {
    const cell = ws.getRow(3).getCell(c);
    cell.value = label;
    cell.font = { bold: true, color: { argb: 'FFFFFFFF' } };
    cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF2F5555' } };
    cell.alignment = { horizontal: 'center' };
  }

  const startDataRow = 4;
  const lastParticipantRow = startDataRow + Math.max(report.participants.length - 1, 0);
  const instrHeaderRow = lastParticipantRow + 2;
  const summaryStartRow = instrHeaderRow + report.instructors.length + 3;

  // Pricing reference cells
  const tipRow = summaryStartRow;
  const fixedAdultRow = summaryStartRow + 4;
  const realAdultRow = summaryStartRow + 5;
  const fixedChildRow = summaryStartRow + 6;
  const realChildRow = summaryStartRow + 7;

  const firstDayL = colLetter(firstDayCol);
  const lastDayL = colLetter(lastDayCol);
  const totalL = colLetter(totalCol);
  const depositL = colLetter(depositCol);
  const lastPayL = colLetter(lastPayCol);
  const balanceL = colLetter(balanceCol);

  // Participant rows
  report.participants.forEach((p, idx) => {
    const r = startDataRow + idx;
    const row = ws.getRow(r);
    row.getCell(1).value = idx + 1;
    row.getCell(2).value = p.participant.currentGroupName ?? '';
    row.getCell(3).value = p.participant.lastName;
    row.getCell(4).value = p.participant.firstName;
    days.forEach((d, i) => {
      row.getCell(firstDayCol + i).value = p.pointsByDay[d] ?? 0;
    });

    const priceCellRef = p.effectiveCategory === 'A' ? `$J$${fixedAdultRow}` : `$J$${fixedChildRow}`;
    const directExtra = p.directCostRon > 0 ? `+${p.directCostRon}` : '';
    row.getCell(totalCol).value = {
      formula: `ROUNDUP(SUM(${firstDayL}${r}:${lastDayL}${r})*ROUNDUP(${priceCellRef},1),0)${directExtra}`,
      result: p.totalRon,
    };
    row.getCell(depositCol).value = p.depositRon;
    days.forEach((d, i) => {
      const payAmt = p.paymentsByDay[d] ?? 0;
      if (payAmt !== 0) row.getCell(firstPayCol + i).value = payAmt;
    });
    row.getCell(balanceCol).value = {
      formula: `SUM(${depositL}${r}:${lastPayL}${r})-${totalL}${r}`,
      result: p.balanceRon,
    };
    row.getCell(commentCol).value = p.participant.comment ?? '';
  });

  // Instructors header & totals row
  ws.getRow(instrHeaderRow).getCell(2).value = 'Ski & SB Instructors';
  ws.getRow(instrHeaderRow).getCell(2).font = { bold: true };
  if (report.participants.length > 0) {
    for (const c of [totalCol, depositCol, ...days.map((_, i) => firstPayCol + i), balanceCol]) {
      const l = colLetter(c);
      ws.getRow(instrHeaderRow).getCell(c).value = {
        formula: `SUM(${l}${startDataRow}:${l}${lastParticipantRow})`,
      };
      ws.getRow(instrHeaderRow).getCell(c).font = { bold: true };
    }
  }

  // Instructor rows
  report.instructors.forEach((instr, idx) => {
    const r = instrHeaderRow + 1 + idx;
    const row = ws.getRow(r);
    row.getCell(3).value = instr.participant.lastName;
    row.getCell(4).value = instr.participant.firstName;
    days.forEach((d, i) => {
      row.getCell(firstDayCol + i).value = instr.pointsByDay[d] ?? 0;
    });
  });

  // Summary / Pricing block
  ws.getCell(`I${tipRow}`).value = 'Tip tabara (Adulti sau Copii)';
  ws.getCell(`J${tipRow}`).value = camp.pricingCategory;

  ws.getCell(`I${summaryStartRow + 1}`).value = 'Total Points Used participants Adulti';
  ws.getCell(`J${summaryStartRow + 1}`).value = report.totals.participantPointsAdult;

  ws.getCell(`I${summaryStartRow + 2}`).value = 'Total Points Used participants Copii';
  ws.getCell(`J${summaryStartRow + 2}`).value = report.totals.participantPointsChild;

  ws.getCell(`I${summaryStartRow + 3}`).value = 'Total Points Used instructors';
  ws.getCell(`J${summaryStartRow + 3}`).value = report.totals.instructorPoints;

  ws.getCell(`I${fixedAdultRow}`).value = 'Price per Point fixed (Adults)';
  ws.getCell(`J${fixedAdultRow}`).value = camp.pricing.fixedPointPriceAdult;

  ws.getCell(`I${realAdultRow}`).value = 'Price per Point real (Adults)';
  ws.getCell(`J${realAdultRow}`).value = report.pricing.realPointPriceAdult;

  ws.getCell(`I${fixedChildRow}`).value = 'Price per Point fixed (Children)';
  ws.getCell(`J${fixedChildRow}`).value = camp.pricing.fixedPointPriceChild;

  ws.getCell(`I${realChildRow}`).value = 'Price per Point real (Children)';
  ws.getCell(`J${realChildRow}`).value = report.pricing.realPointPriceChild;

  // Money Balance & Points Control sheet for clean readability
  const finSheet = wb.addWorksheet('Control & Finante');
  finSheet.addRow(['Secțiune', 'Indicator', 'Adulti / Valoare', 'Copii']);
  finSheet.getRow(1).font = { bold: true };

  finSheet.addRow(['Points Control', 'Points before camp', report.pointsControl.adult.pointsBeforeCamp, report.pointsControl.child.pointsBeforeCamp]);
  finSheet.addRow(['Points Control', 'Points bought + introduced', report.pointsControl.adult.pointsAddedTotal, report.pointsControl.child.pointsAddedTotal]);
  finSheet.addRow(['Points Control', 'Points used', report.pointsControl.adult.pointsUsed, report.pointsControl.child.pointsUsed]);
  finSheet.addRow(['Points Control', 'Calculated rest points', report.pointsControl.adult.calculatedRestPoints, report.pointsControl.child.calculatedRestPoints]);
  finSheet.addRow(['Points Control', 'Real points on cards', report.pointsControl.adult.realPointsOnCards, report.pointsControl.child.realPointsOnCards]);
  finSheet.addRow(['Points Control', 'Excess / missing points', report.pointsControl.adult.excessOrMissingPoints, report.pointsControl.child.excessOrMissingPoints]);
  finSheet.addRow([]);
  finSheet.addRow(['Money Balance', 'Amount collected (RON)', report.moneyBalance.amountCollectedRon]);
  finSheet.addRow(['Money Balance', 'Amount spent participants real (RON)', report.moneyBalance.amountSpentParticipantsRealRon]);
  finSheet.addRow(['Money Balance', 'Amount spent instructors real (RON)', report.moneyBalance.amountSpentInstructorsRealRon]);
  finSheet.addRow(['Money Balance', 'Value excess/missing points (RON)', report.moneyBalance.valueExcessOrMissingPointsRon]);
  finSheet.addRow(['Money Balance', 'Other expenses (RON)', report.moneyBalance.otherExpensesRon]);
  finSheet.addRow(['Money Balance', 'Private cars expenses (RON)', report.moneyBalance.privateCarsExpensesRon]);
  finSheet.addRow(['Money Balance', 'Amount remaining (RON)', report.moneyBalance.amountRemainingRon]);
  finSheet.addRow([]);
  finSheet.addRow(['Cashier', 'Cash opening balance', report.cashier.openingBalance]);
  finSheet.addRow(['Cashier', 'Collected Cash', report.cashier.collectedCashRon]);
  finSheet.addRow(['Cashier', 'Collected Card/Revolut', report.cashier.collectedNonCashRon]);
  finSheet.addRow(['Cashier', 'Ski pass payment', -report.cashier.skiPassPaymentRon]);
  finSheet.addRow(['Cashier', 'Other costs payment', -report.cashier.otherExpensesPaymentRon]);
  finSheet.addRow(['Cashier', 'Cash closing balance', report.cashier.cashClosingBalance]);
  finSheet.addRow(['Cashier', 'Real cash counted', report.cashier.realCashCounted ?? '']);
  finSheet.addRow(['Cashier', 'Cash difference', report.cashier.cashDifference ?? '']);

  // Physical Cards sheet
  const cardsSheet = wb.addWorksheet('Cartele');
  cardsSheet.addRow(['Tip (A/C)', 'Serial Nr.', 'Instructor', 'Before camp', 'Loaded', 'Tracked used', 'Est. rest', 'After real', 'Diff']);
  cardsSheet.getRow(1).font = { bold: true };
  for (const cr of report.cardReconciliations) {
    cardsSheet.addRow([
      cr.card.cardType,
      cr.card.serialNumber,
      cr.card.assignedInstructorName ?? '',
      cr.card.pointsBeforeCamp,
      cr.card.pointsLoadedInCamp,
      cr.pointsUsedTracked,
      cr.estimatedRemaining,
      cr.card.pointsAfterCampReal ?? '',
      cr.differenceVsReal ?? '',
    ]);
  }

  // Reference lifts list on Points sheet bottom
  const liftsStartRow = summaryStartRow + 9;
  ws.getCell(`B${liftsStartRow}`).value = POIANA_BRASOV_LOCATION_NAME;
  const liftsToWrite = camp.lifts.length > 0 ? camp.lifts : POIANA_BRASOV_DEFAULT_LIFTS;
  liftsToWrite.forEach((l, i) => {
    ws.getCell(`C${liftsStartRow + i}`).value = l.name;
    ws.getCell(`D${liftsStartRow + i}`).value = `${l.defaultPoints} pt`;
  });

  const arrayBuffer = await wb.xlsx.writeBuffer();
  return new Uint8Array(arrayBuffer);
}
