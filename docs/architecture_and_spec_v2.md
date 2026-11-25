# PdF Points v2 — Arhitectură Tehnică & Specificație de Produs

> [!NOTE]
> Acest document sintetizează toate deciziile stabilite în sesiunea `/grill-me`, analiza codului actual din [`MateiEne/pdf-points`](https://github.com/MateiEne/pdf-points) și analiza formulelor reale din fișierele Excel (`04-Points-Chart-2024-*.xlsx` pentru Adulți, Copii, Adolescenți, Snowboard și OSCEB).

---

## 1. Rezumat Executiv & Decizii de Arhitectură

| Dimensiune | Decizie v2 | Motivație |
| :--- | :--- | :--- |
| **Mobile (Instructori)** | **Flutter** (Android & iOS, offline-first, RO/EN) | Performanță nativă pe pârtie, GPS/GPX în fundal, geofencing, cache offline pentru hartă și date. |
| **Web (Admin + Participanți)** | **React + TypeScript + Vite** (Tailwind + TanStack Table + MapLibre/Leaflet) | Editor tip spreadsheet superior față de Flutter Web, încărcare instantă pe telefon pentru Portal Participanți, hărți GPX fluide. |
| **Backend & Sync** | **Firebase** (Firestore offline persistence, Auth, Storage, Cloud Functions v2, FCM) | Infrastructură deja folosită în v1, sync offline nativ fără conflicte prin evenimente append-only, costuri minime pe sezon. |
| **Sursă de adevăr Excel** | **Web Admin = Sursă de adevăr** + Import `.xlsx` inițial + Export `.xlsx` fidel | Elimină introducerea manuală de pe WhatsApp și erorile de formule (ex. bug-ul `$J$86` vs `$J$85` găsit în `Copii 1`), păstrând compatibilitatea contabilă. |
| **Tipuri de tabere** | **Poiana Brașov Adulți** (Ski/SB/Adolescenți), **Poiana Brașov Copii** (tarife & cartele separate `A`/`C`), **Ski de Tură** (puncte + urcări custom în RON + plătit direct) | Acoperă 100% cazurile reale fără a complica fluxul zilnic de pe pârtie. |
| **Repository** | **Monorepo** pe branch nou `v2` în `MateiEne/pdf-points` (`apps/mobile`, `apps/web`, `firebase/`) + medii separate `dev` / `prod` | Cod versionat unitar, contracte de date și reguli Firestore într-un singur loc. |

---

## 2. Arhitectură Generală de Sistem

```mermaid
flowchart TD
    subgraph Mobile["Mobile App (Flutter - Instructori, RO/EN)"]
        MUI["UI Rapid pe Partii (1-tap Lifts, Alerte, Harta)"]
        MOFF["Firestore Offline Cache + Local SQLite (GPX & Map Tiles)"]
        MGPS["Location Engine (Geofence Poiana, Hybrid/GPX, Track Me)"]
    end

    subgraph Web["Web App (React + TypeScript)"]
        WADM["Admin Panel (Spreadsheet, Cartele, Casierie, Check-out)"]
        WPRT["Participant Portal (OTP Email, Puncte, Sold, GPX, Wrapped)"]
    end

    subgraph FB["Firebase Backend (dev / prod)"]
        AUTH["Firebase Auth (Admin & Instructori)"]
        FS["Cloud Firestore (Source of Truth + Security Rules)"]
        ST["Firebase Storage (Fisiere .gpx, Exporturi, Imagini)"]
        CF["Cloud Functions v2 (Email OTP, Portal API, Strava OAuth, Alerte FCM)"]
        FCM["Firebase Cloud Messaging (Push: Alerte & Cerere Locatie)"]
    end

    subgraph EXT["Servicii Externe"]
        MAIL["Email Provider (Resend / Brevo - Free Tier OTP)"]
        STRAVA["Strava API (OAuth2 + Upload Activity)"]
        TILES["OpenStreetMap / OpenSnowMap Tiles (Cache Offline)"]
    end

    MUI --> MOFF
    MGPS --> MOFF
    MOFF <-->|"Auto-sync la WiFi / 4G"| FS
    MOFF -->|"Upload .gpx pe WiFi"| ST
    MUI --> AUTH
    WADM --> AUTH
    WADM <--> FS
    WADM --> ST
    WPRT -->|"OTP + Scoped Session Token"| CF
    CF --> FS
    CF --> ST
    CF --> MAIL
    CF --> STRAVA
    CF --> FCM
    FCM --> MUI
    MGPS --> TILES
```

---

## 3. Structura Monorepo (`branch: v2`)

```text
pdf-points/
├── apps/
│   ├── mobile/                       # Flutter (Android & iOS) - Instructori
│   │   ├── lib/
│   │   │   ├── core/                 # Theme, i18n (RO/EN), DI, error handling, constants
│   │   │   ├── data/
│   │   │   │   ├── models/           # Freezed/JSON models aliniate cu schema Firestore
│   │   │   │   ├── local/            # Drift (SQLite) pentru GPX trackpoints & offline queue
│   │   │   │   └── repositories/     # Camp, LiftEvent, Card, Location, Alert, Gpx repos
│   │   │   ├── services/
│   │   │   │   ├── location_service.dart    # Geofencing Poiana, Hybrid, Track Me, GPX
│   │   │   │   ├── map_cache_service.dart   # Pre-cache tile-uri + contururi Poiana Brasov
│   │   │   │   ├── sync_service.dart        # Status sincronizare & upload GPX pe WiFi
│   │   │   │   └── push_service.dart        # FCM alerte 1-tap & cerere locatie ("Cauta")
│   │   │   └── features/
│   │   │       ├── auth/             # Login Email/Google + Join Camp Code
│   │   │       ├── group/            # Grupa mea, 1-tap Add Lift, Guest Lift, Card Badge
│   │   │       ├── map/              # Harta live instructori, Alerte, Request Location
│   │   │       ├── gpx/              # Inregistrare GPX, Statistici, Strava Upload
│   │   │       └── settings/         # Limba RO/EN, Mod GPS, Sync & Cache offline
│   └── web/                          # React + TypeScript + Vite
│       ├── src/
│       │   ├── features/
│       │   │   ├── admin/
│       │   │   │   ├── camps/        # Lista tabere, creare din template/Excel, Lock Camp
│       │   │   │   ├── spreadsheet/  # Tab 1: Participanti, Instructori, Puncte, Avans, Sold
│       │   │   │   ├── checkout/     # Ecran dedicat Receptie / Check-out (Cash/Card/Revolut)
│       │   │   │   ├── cards/        # Tab 2: Cards bought/introduced, Serial Nr., Points Control
│       │   │   │   ├── finance/      # Tab 3: Other Expenses, Private Cars, Cashier, Money Balance
│       │   │   │   ├── live-map/     # Harta live instructori & istoric GPX pentru admin
│       │   │   │   └── catalogs/     # Catalog reutilizabil: Instructori, Sezoane, Instalatii
│       │   │   └── portal/           # Portal Participanti (/camp/:campCode)
│       │   │       ├── auth/         # Email OTP + fallback QR revendicare
│       │   │       ├── dashboard/    # Puncte pe zile, Cost estimat, Avans, Balance
│       │   │       ├── tracks/       # Harta GPX zilnica, Export .gpx, Upload Strava
│       │   │       └── wrapped/      # "Camp Wrapped" shareable card la final de tabara
│       │   ├── lib/
│       │   │   ├── calculations.ts   # Motor financiar unic (identic cu Excel + teste unitare)
│       │   │   └── excel/            # Import & Export .xlsx (SheetJS / ExcelJS cu formule)
├── firebase/
│   ├── firestore.rules               # Reguli stricte de securitate (zero leak intre participanti)
│   ├── firestore.indexes.json        # Indexuri compuse pentru query-uri rapide
│   ├── storage.rules                 # Acces securizat la .gpx si imagini
│   └── functions/                    # Cloud Functions v2 (TypeScript)
│       ├── src/
│       │   ├── portal/               # sendEmailOtp, verifyEmailOtp, getParticipantPortalData
│       │   ├── strava/               # stravaAuthUrl, stravaCallback, uploadGpxToStrava
│       │   ├── notifications/        # onAlertCreated, requestInstructorLocation
│       │   └── camps/                # lockCamp, auditTriggers, duplicateLiftCheck
└── docs/
    └── architecture_and_spec_v2.md
```

---

## 4. Modelul de Date Firestore (Offline-First & Conflict-Free)

Principiu cheie: **evenimentele de pe pârtie (`liftEvents`, `payments`, `alerts`, `auditLogs`) sunt documente individuale cu ID generat pe client (UUID v4)** — niciodată array-uri suprascrise în același document. Astfel, dacă doi instructori lucrează offline simultan (chiar și pentru același participant rătăcit), sincronizarea la WiFi nu produce **niciun conflict de scriere**.

### 4.1 Colecții Top-Level (Catalog Reutilizabil & Utilizatori)

- **`users/{uid}`**
  - `role`: `'admin' | 'instructor'`
  - `firstName`, `lastName`, `email`, `phone`, `discipline`: `'ski' | 'snowboard' | 'both'`
  - `preferredLanguage`: `'ro' | 'en'`
  - `fcmTokens`: `string[]`
  - `stravaConnected`: `boolean` *(token-urile OAuth reale sunt stocate separat în `privateIntegrations/{uid}` accesibil doar Cloud Functions!)*
  - `active`: `boolean`

- **`seasons/{seasonId}`** *(Catalog reutilizabil de prețuri & instalații per sezon, ex. `2026-2027`)*
  - `name`: `"Sezon 2026-2027"`
  - `officialAdultCardPoints`: `240`, `officialAdultCardPrice`: `850`
  - `officialChildCardPoints`: `240`, `officialChildCardPrice`: `460`
  - `discountPercent`: `20` *(→ preț redus real: `680` / `368` RON)*
  - `fixedPointPriceAdult`: `4.2`, `fixedPointPriceChild`: `2.6`
  - `suggestedDeposits`: `{ advanced: 400, intermediate2: 300, intermediate1: 200, beginner: 100 }`
  - `defaultCarRatePerKm`: `1.5`, `defaultKmPerTrip`: `36`
  - `defaultLifts`: array cu instalațiile Poiana Brașov (`Capra Neagră (A) = 6`, `Kanzel (B) = 5`, `Postăvarul Express (C) = 6`, `Ruia (J) = 4`, `Lupului (I) = 3`, `Kanzel (E) = 2`, `Ruia (F) = 2`, `Subteleferic (G) = 2`, `Bradul (D) = 2`, `Stadion (H) = 1`, cu `type`, `verticalMeters`, `coords`).

### 4.2 Colecția `camps/{campId}` și Subcolecțiile Ei

- **`camps/{campId}`**
  - `name`: `"Copii 1 - 2027"`
  - `campCode`: `"copii1-2027"` *(slug scurt pentru URL-ul portalului: `/camp/copii1-2027`)*
  - `joinCode`: `"pdfiarna"` *(cod acces instructori)*
  - `campType`: `'adult_ski' | 'adult_snowboard' | 'adult_mixed' | 'adolescents' | 'kids' | 'ski_touring'`
  - `pricingCategory`: `'A' | 'C'` *(echivalentul celulei `J79` din Excel — determină dacă participanții folosesc tarif Adult sau Copil)*
  - `locationMode`: `'poiana_brasov' | 'multi_location'`
  - `skiDays`: `string[]` *(ex. `["2027-01-04", "2027-01-05", "2027-01-06", "2027-01-07"]` — flexibil N zile, nu hardcodat 4/5!)*
  - `status`: `'draft' | 'active' | 'locked' | 'archived'` *(când e `'locked'`, instructorii nu mai pot edita urcări din nicio zi)*
  - `pricing`: snapshot al tarifelor sezonului (editabil per tabără: `fixedPointPriceAdult`, `fixedPointPriceChild`, `realPointPriceAdult`, `realPointPriceChild`, `officialCardPriceAdult/Child`, `discountPercent`)
  - `lifts`: snapshot al instalațiilor active pentru tabără (inclusiv instalații custom adăugate la Ski de Tură)
  - `cashier`: `{ openingBalance: number, realCashCounted: number | null, notes: string }`
  - `instructorIds`: `string[]`

- **`camps/{campId}/participants/{participantId}`**
  - `sortOrder`: `number` *(păstrează ordinea din Excel)*
  - `firstName`, `lastName`, `phone`, `email`, `emailNormalized`
  - `externalUserId`: `string | null` *(pregătit pentru integrarea cu platforma voastră de înscriere)*
  - `level`: `'beginner' | 'intermediate1' | 'intermediate2' | 'advanced' | null`
  - `pricingCategoryOverride`: `'A' | 'C' | null` *(opțional, dacă într-o tabără mixtă un participant are tarif diferit)*
  - `currentGroupId`, `currentGroupName`
  - `isInstructor`: `boolean`, `linkedUserId`: `string | null`
  - `deposit`: `number` *(Avans inițial, echivalent col `J`)*
  - `settlementStatus`: `'unsettled' | 'settled'`
  - `settledAt`, `settledBy`, `comment`: `string`
  - `claimTokenHash`: `string | null` *(fallback QR one-time pentru revendicare email la recepție)*

- **`camps/{campId}/groups/{groupId}`**
  - `name`, `instructorUid`, `instructorName`, `discipline`, `colorHex`, `createdAt`

- **`camps/{campId}/liftEvents/{eventId}`** *(Append-only — motorul offline-first!)*
  - `day`: `"2027-01-05"` *(ISO date)*
  - `timestamp`: `Timestamp` *(ora locală la turnichet)*
  - `personId`: `string` *(participant sau instructor)*
  - `personIsInstructor`: `boolean`
  - `personGroupIdAtTime`: `string | null` *(păstrează grupa din acel moment chiar dacă se mută în ziua 2!)*
  - `recordedByUid`: `string` *(instructorul care a bifat — poate fi din ALTĂ grupă!)*
  - `isGuestLift`: `boolean` *(true dacă `personId` era din altă grupă)*
  - `pricingMode`: `'points' | 'direct_ron'`
  - `liftId`, `liftName`, `liftType`, `locationName` *(default `"Poiana Brașov"`, sau custom la Ski de Tură)*
  - `points`: `number` *(ex. 6; `0` pentru `direct_ron`)*
  - `directCostRon`: `number` *(pentru Ski de Tură cu urcare în RON; `0` pentru `points`)*
  - `paidDirectlyByParticipant`: `boolean` *(dacă `true`, apare în istoric/statistici, dar costul decontat = `0 RON`)*
  - `cardId`: `string | null` *(cartela fizică de pe care s-a scăzut automat sau manual prin override)*
  - `cardType`: `'A' | 'C' | null` *(Adult pentru instructor, `A`/`C` pentru participant)*
  - `source`: `'mobile_instructor' | 'web_admin_manual'` *(permite și ajustări manuale din editorul tip Excel!)*
  - `deleted`: `boolean` *(soft delete pentru audit & sync offline curat)*
  - `duplicateWarningId`: `string | null` *(setat dacă același `personId` + `liftName` apare în `< 3 min`)*
  - `coords`: `{ lat, lng } | null`
  - `createdAt`, `updatedAt`, `updatedByUid`

- **`camps/{campId}/payments/{paymentId}`** *(Avansuri suplimentare, încasări parțiale, restituiri `-` și decontare finală)*
  - `participantId`, `day` (`"2027-01-07"`), `amountRon` *(pozitiv = încasat, negativ = restituit participantului)*
  - `kind`: `'deposit' | 'daily_payment' | 'refund' | 'checkout_settlement'`
  - `method`: `'cash' | 'card' | 'revolut' | 'transfer'`
  - `createdByUid`, `createdAt`, `note`

- **`camps/{campId}/cards/{cardId}`** *(Inventar cartele fizice — exact secțiunea `Inventory points` din Excel)*
  - `serialNumber`: `"1640-1"`
  - `cardType`: `'A' | 'C'`
  - `assignedInstructorUid`, `assignedInstructorName`
  - `pointsBeforeCamp`: `number` *(puncte existente pe cartelă la început)*
  - `pointsLoadedInCamp`: `number` *(încărcări / cartele noi introduse pe parcurs)*
  - `pointsAfterCampReal`: `number | null` *(citite fizic de pe cartelă seara/la final)*
  - `status`: `'active' | 'depleted' | 'returned'`
  - `notes`: `string` *(ex. `"personal"`, `"împrumutată ziua 2"`)*

- **`camps/{campId}/cardTransactions/{txId}`** *(Secțiunile `Cards bought` & `Cards introduced` din Excel)*
  - `kind`: `'bought' | 'introduced'`
  - `cardType`: `'A' | 'C'`
  - `date`, `cardCount`, `pointsPerCard` (`240`), `totalPoints`, `costRon`, `comment`

- **`camps/{campId}/expenses/{expenseId}`** *(Secțiunile `Other Expenses` & `Transportation private cars`)*
  - `kind`: `'other' | 'private_car'`
  - `date`, `reason` *(ex. `"Parcare"`)*, `amountRon`
  - Pentru `private_car`: `driverName`, `km`, `ratePerKm` (`1.5`), `trips`

- **`camps/{campId}/liveLocations/{instructorUid}`** *(1 singur document per instructor, suprascris la ping — cost minim Firestore!)*
  - `lat`, `lng`, `accuracyMeters`, `altitudeMeters`, `batteryPercent`
  - `mode`: `'idle' | 'hybrid' | 'high_accuracy_gpx' | 'search_boost'`
  - `lastLiftName`, `groupName`, `updatedAt`
  - `activeLocationRequest`: `{ requestedByUid, requestedByName, expiresAt } | null`

- **`camps/{campId}/alerts/{alertId}`** *(Alerte 1-tap între instructori)*
  - `type`: `'lost_participant' | 'low_points' | 'meetup' | 'emergency'`
  - `createdByUid`, `createdByName`, `participantId` *(opțional)*, `participantName`, `message`
  - `lat`, `lng`, `status`: `'open' | 'resolved'`, `createdAt`, `resolvedAt`

- **`camps/{campId}/gpxTracks/{trackId}`**
  - `instructorUid`, `instructorName`, `groupId`, `groupName`, `day` (`"2027-01-05"`)
  - `storagePath`: `"camps/{campId}/gpx/{day}/{trackId}.gpx"`
  - `simplifiedPolyline`: `string` *(encoded polyline pentru randare instantă pe hartă fără a descărca fișierul mare `.gpx`)*
  - `stats`: `{ distanceKm, verticalDropM, verticalAscentM, maxSpeedKmh, durationMinutes, liftCount }`
  - `associatedParticipantIds`: `string[]` *(calculat automat din grupa instructorului + participanții cărora le-a bifat urcări în acea zi!)*
  - `startedAt`, `endedAt`, `uploadedAt`

- **`camps/{campId}/auditLogs/{logId}`**
  - `actorUid`, `actorName`, `actorRole`, `action` *(ex. `LIFT_EDITED`, `LIFT_DELETED`, `PAYMENT_ADDED`, `CAMP_LOCKED`)*, `entityType`, `entityId`, `before`, `after`, `timestamp`

---

## 5. Motorul Financiar & Compatibilitate Excel

Toate calculele vor trăi într-un modul pur, testat unitar (`calculations.ts` pe Web/Functions și oglindit în Dart pentru previzualizări), identic cu logica voastră din Excel (corectând bug-ul de formulă din `Copii 1`):

1. **Cost total participant (`Total RON`)**:
   - Pentru urcările pe **puncte** (Poiana Brașov):
     $$\text{CostPuncte} = \lceil \text{TotalPuncte} \times \text{ROUNDUP}(\text{PrețFixPunct}_{A|C},\ 1) \rceil$$
   - Pentru urcările **Ski de Tură (`direct_ron`)**:
     $$\text{CostDirect} = \sum_{\text{paidDirectly} = \text{false}} \text{directCostRon}$$
   - $\text{TotalRON} = \text{CostPuncte} + \text{CostDirect}$

2. **Sold participant (`Balance RON`)**:
   $$\text{Balance} = (\text{Deposit} + \sum \text{Plăți/Restituiri}) - \text{TotalRON}$$
   - `Balance > 0` → **Are de primit** (verde, ex. `+58 RON`)
   - `Balance < 0` → **Mai are de dat** (roșu, ex. `-171 RON`)
   - `Balance == 0` → **Decontat** (bifat ✓)

3. **Control Puncte (`Points Control` — separat Adult `A` și Copil `C`)**:
   - `pointsUsedAdult` = puncte participanți `A` + **toate punctele instructorilor** (chiar și în tabăra de copii!)
   - `pointsUsedChild` = puncte participanți `C`
   - `calculatedRest = pointsBeforeCamp + pointsBought + pointsIntroduced - pointsUsed`
   - `excessOrMissing = realPointsOnCardsAfterCamp - calculatedRest`
   - **Bonus v2**: același calcul de reconciliere este disponibil și **per instructor / per cartelă fizică**, folosind `cardId` din `liftEvents` — identifici imediat unde au dispărut sau au rămas puncte în plus!

4. **Casierie (`Cashier`) & Balanță Tabără (`Money Balance`)**:
   - `Cashier` calculează automat fluxul de **Cash** (filtrând plățile cu `method === 'cash'`, separate de `Card` / `Revolut`) și compară cu `Real cash` numărat fizic.
   - `Money Balance`: `Amount collected - RealCostParticipants - RealCostInstructors - OtherExpenses - PrivateCars + ValueExcessMissingPoints = Amount Remaining`.

5. **Import & Export `.xlsx`**:
   - **Import**: citește formatul vostru actual (`Points` sheet + `Data` sheet, plus opțional coloane de `Email`, `Phone`, `Level`, `Deposit` dacă există).
   - **Export**: generează un `.xlsx` cu **exact structura și formulele Excel active** (inclusiv tabelele din dreapta: `Cards bought/introduced`, `Inventory points`, `Points Control`, `Other Expenses`, `Private Cars`, `Cashier`, `Money Balance`), gata pentru arhivă sau contabilitate.

---

## 6. Securitate & Confidențialitate (Portal Participanți cu Email OTP)

> [!IMPORTANT]
> **Garanție de confidențialitate**: Participanții **NU primesc niciodată acces direct la colecția Firestore `participants`**. Toate datele din Portalul Participanților trec exclusiv prin Cloud Functions validate cu un JWT semnat și limitat la un singur `(campId, participantId)`.

```mermaid
sequenceDiagram
    actor P as Participant / Parinte
    participant W as Web Portal (/camp/code)
    participant CF as Cloud Functions v2
    participant FS as Firestore
    participant E as Email Provider (Resend/Brevo)

    P->>W: Deschide link tabara + introduce Email
    W->>CF: POST sendEmailOtp(campCode, email)
    CF->>FS: Cauta participant cu emailNormalized in tabara
    Note over CF: Raspuns generic indiferent daca emailul exista (anti-enumerare)
    CF->>FS: Salveaza hash OTP (6 cifre, TTL 10 min, max 5 incercari)
    CF->>E: Trimite email cu codul OTP (0 costuri SMS)
    P->>W: Introduce codul de 6 cifre
    W->>CF: POST verifyEmailOtp(campCode, email, code)
    CF->>FS: Valideaza hash + expirare
    CF-->>W: Returneaza HttpOnly/Signed Session Token (strict pt participantId)
    W->>CF: GET getPortalSummary(token)
    CF->>FS: Citeste STRICT datele, urcarile, platile & GPX-urile lui participantId
    CF-->>W: JSON complet (puncte, sold, trasee GPX, Camp Wrapped)
```

### Cazuri speciale acoperite:
- **Email lipsă inițial (ex. tabăra de copii / participanți noi)**: Adminul sau instructorul poate completa email-ul participantului din aplicație (1 click), SAU recepția afișează un **QR code one-time de revendicare** (`claimToken`, valabil 15 min) pe care participantul/părintele îl scanează și își introduce singur adresa de email (apoi primește OTP pe acel email).
- **Familii cu mai mulți copii pe același email** (foarte frecvent în taberele de copii!): dacă același email apare la 2 copii (frați) în tabără, după un singur OTP părintele vede un selector curat între copiii asociați acelui email + totalul consolidat al familiei!
- **Pregătire integrare platformă de înscriere**: câmpurile `emailNormalized` și `externalUserId` permit ulterior conectarea directă prin SSO / webhook fără migrare de date.

---

## 7. Aplicația Mobilă Instructori (Flutter Offline-First)

### 7.1 Flux UX rapid la frig (cu mănuși)
- **Ecran principal „Grupa Mea”**:
  - Header cu badge discret pentru cartelele alocate (`A: 1640-1 (~128p)` | `C: 3377-2 (~42p)` — portocaliu când scade sub pragul configurabil, ex. `20p`).
  - Banner mic de status sync: `Offline • 4 urcări salvate local` (se sincronizează automat la WiFi/4G).
  - Buton mare **„+ Adaugă Urcare”**:
    1. Alege instalația (reține ultima instalație; pentru Ski de Tură are tab **„Custom / RON”** cu bifă `Plătit direct de participant`).
    2. Participanții din grupa curentă + instructorul sunt pre-selectați cu toggle-uri mari (ușor de apăsat cu mănuși).
    3. Buton rapid **„+ Participant din altă grupă”** (căutare instantă în cache-ul local al tuturor participanților taberei — înregistrează urcarea *fără* să-l mute din grupa lui).
    4. Opțional (expandabil 1 tap): **„Altă cartelă”** dacă instructorul a scanat de pe cartela altui coleg.
    5. La salvare: **detectare locală de dubluri** (`< 3 min` aceeași persoană + aceeași instalație → toast/confirmare), actualizare automată a soldului estimat pe cartelă și (dacă e online) refresh automat al poziției pe hartă.
- **Editare & Zile trecute**: Instructorul poate vedea și edita/șterge propriile urcări pe toate zilele taberei (cu jurnal automat în `auditLogs`), până când adminul marchează tabăra ca `locked`.
- **Raport de backup**: Păstrăm butonul „Copiază rezumatul zilei (WhatsApp)” ca plasă de siguranță pentru situațiile fără net până seara târziu.
- **Bilingv RO / EN**: Schimbare instantă din setări pentru instructorii străini.

### 7.2 Harta Live, Economie de Baterie, Geofencing & GPX

| Mod / Funcționalitate | Comportament tehnic | Impact baterie |
| :--- | :--- | :--- |
| **Geofencing Poiana Brașov** | Perimetru (poligon/rază ~4 km centrat pe Poiana Brașov / Masivul Postăvarul) monitorizat nativ de OS (`CLCircularRegion` iOS / `GeofencingClient` Android). Activează automat tracking-ul când intri în zonă și îl oprește automat când pleci! | Negligibil (~0.5%/zi) |
| **Buton `Track Me / Stop Track Me`** | Override manual pentru **Ski de Tură** (când se merge în alte zone în afara geofence-ului Poiana Brașov) sau pentru a opri manual tracking-ul oricând. | Controlat de utilizator |
| **Mod Hibrid Economic (Default)** | Actualizare GPS cu acuratețe `balanced` la fiecare **2–3 min** (sau distanță >150m), suspendat automat dacă telefonul stă pe loc (>5 min), plus ping gratuit la fiecare urcare bifată. Nu face retry agresiv în zone fără semnal! | Foarte mic (~3–5%/zi) |
| **Mod GPX Acuratețe Mare (Setări)** | Configurabil din Setări de fiecare instructor: înregistrare continuă adaptivă (la fiecare 5–10m sau 3–5s, filtrată de zgomot GPS & pauze), salvată local în SQLite (`Drift`). Harta live reutilizează același stream GPS (trimite doar 1 ping ușor la 2 min) → zero wakeup GPS dublu! | Mediu (~12–18%/zi) |
| **Buton „Caută” (Request Location)** | Un instructor/admin solicită locația unui alt instructor → Cloud Function trimite push (FCM) → dacă telefonul țintă are net, activează temporar `high_accuracy` pentru 2–10 min (sau trimite imediat 1 fix precis + nivelul bateriei) și revine automat pe modul economic. | Minim (doar la cerere) |
| **Hartă Offline Poiana Brașov** | Pre-descărcare la 1 tap (pe WiFi, ~15–25 MB) a hărții Poiana Brașov cu pârtii și instalații (OpenSnowMap / MapLibre vector tiles). Funcționează complet offline. | Zero consum rețea |
| **Alerte 1-tap** | `Participant rătăcit (+ nume)`, `Fără puncte pe cartelă`, `Întâlnire la mine`, `Urgență / Accidentare` → creează document în `alerts` + push notification cu pin pe hartă tuturor instructorilor și adminilor. | Negligibil |

### 7.3 GPX & Integrare Strava
- La finalul zilei (sau când telefonul detectează WiFi / la tap pe „Finalizează Ziua”), aplicația:
  1. Aplică simplificare Douglas-Peucker ușoară + detectare coborâri vs urcări (folosind altitudinea + timestamp-urile `liftEvents`!).
  2. Generează fișierul standard `.gpx` și îl încarcă în Firebase Storage + salvează `simplifiedPolyline` și `stats` în `gpxTracks`.
  3. **Asociere automată cu participanții**: toți participanții din grupa instructorului în ziua respectivă + orice participant căruia i-a bifat urcări în acea zi primesc automat acces la traseu în Portal.
- **Upload direct în Strava**:
  - Flow OAuth2 standard per utilizator (atât pentru instructori în mobil, cât și pentru participanți în Web Portal) prin Cloud Functions (`stravaAuthUrl` → `stravaCallback` → `uploadGpxToStrava`, `activity_type: AlpineSki / Snowboard / BackcountrySki` dedus automat din `campType`!).
  - Plus buton 1-tap **„Descarcă `.gpx`”** pentru utilizatorii care folosesc Garmin, Apple Health, Slopes sau preferă import manual.

---

## 8. Aplicația Web (React + TypeScript)

### 8.1 Panoul Web Admin
Organizat curat pe 6 secțiuni per tabără + Catalog Global:
1. **Tab 1 — Participanți, Instructori & Puncte (Spreadsheet UI)**:
   - Grid rapid tip Excel (`TanStack Table`) cu navigare din tastatură, filtrare după grupă/status, editare inline pentru `Group`, `Deposit`, plăți zilnice, comentarii, corecturi manuale de puncte (cu indicator vizual când o celulă a fost editată manual vs calculată din urcările instructorilor).
   - Click pe orice celulă de puncte (ex. `32` pentru David pe `14-Feb`) → deschide un drawer cu **lista exactă de urcări** (ora, instalația, cine a bifat, cartelă, avertizare dublură).
   - Butoane: `Import .xlsx`, `Export .xlsx (format complet)`, `Blochează Tabăra (Lock)`.
2. **Ecran Dedicat „Recepție / Check-out”**:
   - Optimizat pentru laptop/tabletă la recepție în ultima seară: bară mare de progres (`42 / 58 decontați`), căutare instantă după nume, card clar cu **Total Puncte**, **Total RON**, **Avans**, și sumă uriașă evidențiată (**„DE ÎNCASAT: 171 RON”** / **„DE RESTITUIT: 58 RON”**), selecție rapidă `Cash` / `Card` / `Revolut`, buton **„Confirmă & Marchează Decontat”** (actualizează automat `payments` + `Cashier`).
3. **Tab 2 — Cartele & Control Puncte**:
   - Sub-tabelele `Cards bought`, `Cards introduced`, `Inventory points` (`Serial Nr.`, `A`/`C`, `Before`, `Loaded`, `Estimat live din aplicație`, `After real`, `Diferență per cartelă/instructor`) și sumarul `Points Control` separat Adult / Copil.
4. **Tab 3 — Cheltuieli, Transport & Casierie**:
   - `Other Expenses` (Parcare etc.), `Transportation private cars` (km × tarif), `Cashier` (Cash Opening + Cash Collected − Plăți cash = Expected vs Real Cash) și `Money Balance` final al taberei.
5. **Tab 4 — Hartă Live & Trasee GPX**:
   - Poziția live a tuturor instructorilor, alerte active, buton „Caută” (request location) și vizualizare/descărcare GPX pe zile și grupe.
6. **Catalog Global (între tabere)**:
   - Instructori, Sezoane & Tarife, Instalații Poiana Brașov (clonezi un sezon în 5 secunde la tabăra următoare).

### 8.2 Portalul Participanților (`/camp/:campCode`)
- Design mobile-first curat, rapid, accesibil fără instalare de aplicație.
- **Dashboard personal**: puncte pe zile, breakdown pe instalații (cu iconițele de gondolă/telecabină/telescaun/teleschi), cost estimat RON, avans plătit, **rest de plată / de primit** actualizat live, buton contact instructor (dacă e activat).
- **Traseele mele (GPX)**: hartă interactivă pe zile, statistici (km, diferență de nivel, viteză max, nr. urcări), buton **„Descarcă .gpx”** și **„Upload în Strava”**.
- **„Camp Wrapped”**: la finalul taberei (sau când adminul activează), pagină/card vizual shareable (exportabil ca imagine PNG pentru Instagram Stories / WhatsApp) cu totalul taberei: toate traseele suprapuse pe harta Postăvarul, total vertical drop, instalația preferată, nr. total de urcări și km schiați!

---

## 9. Plan de Implementare pe Faze (Roadmap)

Fiecare fază este livrabilă și testabilă end-to-end independent:

| Faza | Livrabile principale | Criteriu de verificare („Done”) |
| :--- | :--- | :--- |
| **Faza 1 — Fundație & Motor Financiar** | Structură monorepo `v2` (`apps/mobile`, `apps/web`, `firebase/`), setup Firebase `dev`/`prod`, Firestore Schema + Security Rules + Indexes, motorul `calculations.ts` cu teste unitare validate față de **toate cele 6 fișiere Excel reale din 2024**! | Testele automate reproduc la ban calculele din `Adulti 3`, `Copii 1` (cu formula corectată), `Adolescenti`, `Snowboard` și `OSCEB`. |
| **Faza 2 — Web Admin Complet (React)** | Autentificare Admin, Catalog Sezoane/Instructori, Import/Export `.xlsx`, Tab 1 (Spreadsheet + drawer urcări + detectare dubluri + Audit Log), Ecran Recepție Check-out, Tab 2 (Cartele & Points Control), Tab 3 (Cheltuieli, Transport, Casierie, Money Balance). | Adminul poate importa `04-Points-Chart-2024-Schi_Adulti_3-EMPTY.xlsx`, gestiona o tabără completă și exporta `.xlsx` funcțional cu formule. |
| **Faza 3 — Mobile Instructori Offline-First (Flutter)** | Auth (Email/Google + cod tabără), i18n RO/EN, Offline-first Firestore + status sync, Grupa mea, 1-tap Add Lift (Poiana + Ski de Tură RON/plătit direct + Guest Lift din altă grupă), badge sold cartele A/C cu auto-scădere & override, editare zile trecute (până la Lock), detectare dubluri, backup WhatsApp. | Test complet în Airplane Mode: instructorul înregistrează o zi întreagă de urcări (inclusiv guest lifts și editări), pornește WiFi → toate datele apar instant și fără conflicte în Web Admin. |
| **Faza 4 — Hartă Live, Geofencing, Alerte & GPX/Strava** | Hartă offline Poiana Brașov, Geofencing auto-on/auto-off + buton `Track Me / Stop Track Me`, Mod Hibrid Economic vs GPX Acuratețe Mare în SQLite, Buton „Caută” (FCM request location), Alerte 1-tap, generare & upload `.gpx`, asociere automată la participanți, Cloud Functions Strava OAuth. | Test pe teren/emulator: geofence trigger, generare `.gpx` offline, upload la WiFi, afișare pe hartă și upload real în Strava. |
| **Faza 5 — Portal Participanți & Camp Wrapped** | Cloud Functions Email OTP (Resend/Brevo) + fallback QR revendicare + suport multi-copil/părinte, Web Portal mobile-first (puncte, sold, hartă GPX, download `.gpx` + Strava), generator vizual „Camp Wrapped” (PNG shareable). | Test securitate: verificat că un token de participant nu poate accesa sub nicio formă datele altui participant (unit tests pe Firestore Rules + Cloud Functions). |

---

## 10. Decizii Operaționale Confirmate (`dev` / `prod`)

- **Mediu `dev` Firebase**: **Firebase Emulator Suite** local (Auth, Firestore, Functions, Storage), păstrând proiectul Firebase actual strict pentru `prod`.
- **Integrări externe (Email OTP & Strava)**: configurate prin variabile de mediu (`.env` / Firebase Secrets) cu implementări **mock în `dev`** (OTP logat/returnat în emulator, Strava mock upload), gata de conectat la Resend/Brevo și Strava Developer App la deploy.
- **Status**: Specificație aprobată — trecem la **Faza 1 (Fundație & Motor Financiar)** pe branch-ul `v2`.
