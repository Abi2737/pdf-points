# PdF Points v2 — Arhitectură Tehnică & Specificație de Produs

> [!NOTE]
> Acest document sintetizează toate deciziile stabilite în sesiunea `/grill-me`, revizuirile ulterioare, analiza codului actual din [`MateiEne/pdf-points`](https://github.com/MateiEne/pdf-points) și analiza formulelor reale din fișierele Excel (`04-Points-Chart-2024-*.xlsx` pentru Adulți, Copii, Adolescenți, Snowboard și OSCEB).

---

## 1. Rezumat Executiv & Decizii de Arhitectură

| Dimensiune | Decizie v2 | Motivație |
| :--- | :--- | :--- |
| **Instructori — PWA (Web Mobil)** | **PWA în React (`apps/web`, ruta `/instructor`)** cu Service Worker + Firestore IndexedDB offline | Zero fricțiune la instalare (mai ales pe iOS, unde publicarea în App Store e mai complicată); acoperă complet urcări 1-tap offline, cartele, alerte, hartă și ping locație în foreground. |
| **Instructori — Mobil Nativ (ulterior Store)** | **Flutter** (`riverpod` + `go_router` + `freezed` + `drift` + `flutter_map`) pentru Android & iOS | Pregătit pentru publicare ulterioară pe Google Play / App Store; adaugă **geofencing în fundal pe Poiana Brașov**, înregistrare **GPX fiabilă cu ecranul închis** (inclusiv pe iOS) și silent push pentru „Caută”. Partajează 100% același backend Firestore cu PWA! |
| **Web (Admin + Participanți + PWA)** | **React + TypeScript + Vite** (`vite-plugin-pwa`, Tailwind, TanStack Table, MapLibre/Leaflet) | Editor tip spreadsheet superior față de Flutter Web, iconițe `ℹ️` explicative pe toate calculele, încărcare instantă pentru Portal Participanți și PWA Instructori. |
| **Backend & Sync** | **Firebase** (Firestore offline persistence, Auth, Storage, Cloud Functions v2, FCM) | Infrastructură deja folosită în v1 (`pdf-points-de6d9` liber de modificat în dev + Firebase Emulator Suite local), sync offline nativ fără conflicte prin evenimente append-only. |
| **Sursă de adevăr Excel** | **Web Admin = Sursă de adevăr** + Import `.xlsx` inițial + Export `.xlsx` fidel | Elimină introducerea manuală de pe WhatsApp și erorile de formule (ex. bug-ul `$J$86` vs `$J$85` găsit în `Copii 1`), păstrând compatibilitatea contabilă. |
| **Tipuri de tabere** | **Poiana Brașov Adulți** (Ski/SB/Adolescenți), **Poiana Brașov Copii** (tarife & cartele separate `A`/`C`), **Ski de Tură** (puncte + urcări custom în RON + plătit direct) | Acoperă 100% cazurile reale fără a complica fluxul zilnic de pe pârtie. |
| **Repository** | **Monorepo** pe branch nou `v2` în `MateiEne/pdf-points` (`apps/mobile`, `apps/web`, `packages/shared`, `firebase/`) | Cod versionat unitar, contracte de date și reguli Firestore într-un singur loc. |

---

## 2. Arhitectură Generală de Sistem

```mermaid
flowchart TD
    subgraph Mobile["Instructori Nativ (Flutter: Riverpod + GoRouter + Freezed)"]
        MUI["UI Rapid pe Partii (1-tap Lifts, Alerte, Harta, RO/EN)"]
        MOFF["Firestore Offline Cache + Drift SQLite (GPX & Map Tiles)"]
        MGPS["Location Engine (Geofence Poiana, Background GPX, Track Me)"]
    end

    subgraph Web["Web App & PWA (React + TypeScript + Vite PWA)"]
        WPWA["Instructor PWA (/instructor - Offline IndexedDB, Zero Install)"]
        WADM["Admin Panel (Spreadsheet, Info Tooltips, Cartele, Casierie, Check-out)"]
        WPRT["Participant Portal (OTP Email, Puncte, Sold, GPX, Wrapped)"]
    end

    subgraph FB["Firebase Backend (Emulator local + pdf-points-de6d9)"]
        AUTH["Firebase Auth (Admin & Instructori)"]
        FS["Cloud Firestore (Source of Truth + Security Rules)"]
        ST["Firebase Storage (Fisiere .gpx, Exporturi, Imagini)"]
        CF["Cloud Functions v2 (Email OTP, Portal API, Strava OAuth, Alerte FCM, GPX Match)"]
        FCM["Firebase Cloud Messaging (Push: Alerte & Cerere Locatie)"]
    end

    subgraph EXT["Servicii Externe"]
        MAIL["Email Provider (Resend / Brevo - Mock in dev)"]
        STRAVA["Strava API (OAuth2 + Upload Activity - Mock in dev)"]
        TILES["OpenStreetMap / OpenSnowMap Tiles (Cache Offline)"]
    end

    MUI --> MOFF
    MGPS --> MOFF
    MOFF <-->|"Auto-sync la WiFi / 4G"| FS
    MOFF -->|"Upload .gpx pe WiFi"| ST
    MUI --> AUTH
    WPWA <-->|"Offline IndexedDB + Sync"| FS
    WPWA --> AUTH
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
├── packages/
│   └── shared/                       # @pdf-points/shared (TypeScript)
│       └── src/
│           ├── types.ts              # Modele Firestore comune (Web + Functions)
│           ├── constants.ts          # Instalatii Poiana Brasov, geofence, geojson partii
│           ├── calculations.ts       # Motor financiar + breakdown explicativ pt iconite info
│           ├── gpxValidation.ts      # Detectie urcari/coborari GPX, matching instalatii & partii
│           └── excel.ts              # Import & Export .xlsx cu formule active
├── apps/
│   ├── web/                          # React + TypeScript + Vite PWA
│   │   └── src/
│   │       ├── features/
│   │       │   ├── instructor-pwa/   # PWA offline-first pt instructori (/instructor, RO/EN)
│   │       │   ├── admin/
│   │       │   │   ├── camps/        # Lista tabere, creare din template/Excel, Lock Camp
│   │       │   │   ├── spreadsheet/  # Tab 1: Participanti, Instructori, Puncte, Avans, Sold
│   │       │   │   ├── checkout/     # Ecran dedicat Receptie / Check-out (Cash/Card/Revolut)
│   │       │   │   ├── cards/        # Tab 2: Cards bought/introduced, Serial Nr., Points Control
│   │       │   │   ├── finance/      # Tab 3: Other Expenses, Private Cars, Cashier, Money Balance
│   │       │   │   ├── live-map/     # Harta live instructori, GPX & validare urcari/partii
│   │       │   │   └── catalogs/     # Catalog reutilizabil: Instructori, Sezoane, Instalatii
│   │       │   └── portal/           # Portal Participanti (/camp/:campCode)
│   │       │       ├── auth/         # Email OTP + fallback QR revendicare
│   │       │       ├── dashboard/    # Puncte pe zile, Cost cu ℹ️ breakdown, Avans, Balance
│   │       │       ├── tracks/       # Harta GPX, Partii coborate, Export .gpx, Upload Strava
│   │       │       └── wrapped/      # "Camp Wrapped" shareable card la final de tabara
│   └── mobile/                       # Flutter (Android & iOS) - Riverpod + GoRouter + Freezed
│       └── lib/
│           ├── core/                 # Theme, i18n (RO/EN), GoRouter, Riverpod providers
│           ├── data/
│           │   ├── models/           # Freezed + json_serializable immutable models
│           │   ├── local/            # Drift (SQLite) pentru GPX trackpoints & offline queue
│           │   └── repositories/     # Camp, LiftEvent, Card, Location, Alert, Gpx repos
│           ├── services/
│           │   ├── location_service.dart    # Geofencing Poiana, Hybrid, Background GPX, Track Me
│           │   ├── map_cache_service.dart   # Pre-cache tile-uri + partii Poiana Brasov
│           │   ├── sync_service.dart        # Status sincronizare & upload GPX pe WiFi
│           │   └── push_service.dart        # FCM alerte 1-tap & cerere locatie ("Cauta")
│           └── features/
│               ├── auth/             # Login Email/Google + Join Camp Code
│               ├── group/            # Grupa mea, 1-tap Add Lift, Guest Lift, Card Badge
│               ├── map/              # Harta live instructori, Alerte, Request Location
│               ├── gpx/              # Inregistrare GPX, Validare urcari/partii, Strava Upload
│               └── settings/         # Limba RO/EN, Mod GPS, Sync & Cache offline
├── firebase/
│   ├── firestore.rules               # Reguli stricte de securitate (zero leak intre participanti)
│   ├── firestore.indexes.json        # Indexuri compuse pentru query-uri rapide
│   ├── storage.rules                 # Acces securizat la .gpx si imagini
│   └── functions/                    # Cloud Functions v2 (TypeScript)
│       └── src/
│           ├── portal/               # sendEmailOtp, verifyEmailOtp, getParticipantPortalData
│           ├── strava/               # stravaAuthUrl, stravaCallback, uploadGpxToStrava
│           └── notifications/        # onAlertCreated, requestInstructorLocation
└── docs/
    └── architecture_and_spec_v2.md
```

---

## 4. Modelul de Date Firestore (Offline-First & Conflict-Free)

Principiu cheie: **evenimentele de pe pârtie (`liftEvents`, `payments`, `alerts`, `auditLogs`) sunt documente individuale cu ID generat pe client (UUID v4)** — niciodată array-uri suprascrise în același document. Astfel, dacă doi instructori lucrează offline simultan (fie pe Flutter, fie pe PWA), sincronizarea la WiFi nu produce **niciun conflict de scriere**.

### 4.1 Colecții Top-Level (Catalog Reutilizabil & Utilizatori)

- **`users/{uid}`**: `role` (`'admin' | 'instructor'`), `firstName`, `lastName`, `email`, `phone`, `discipline`, `preferredLanguage` (`'ro' | 'en'`), `fcmTokens`, `stravaConnected`, `active`.
- **`seasons/{seasonId}`**: tarife oficiale/reduse/fixe Adult & Copil, `suggestedDeposits`, `defaultCarRatePerKm`, `defaultKmPerTrip`, `defaultLifts` (Poiana Brașov cu coordonate stație jos + sus și diferență de nivel pentru matching GPX!).

### 4.2 Colecția `camps/{campId}` și Subcolecțiile Ei

- **`camps/{campId}`**: `name`, `campCode`, `joinCode`, `campType`, `pricingCategory` (`'A' | 'C'`), `locationMode`, `skiDays: string[]`, `status` (`'draft' | 'active' | 'locked' | 'archived'`), `pricing`, `lifts`, `cashier`, `instructorIds`.
- **`camps/{campId}/participants/{participantId}`**: `sortOrder`, `firstName`, `lastName`, `phone`, `email`, `emailNormalized`, `externalUserId`, `level`, `pricingCategoryOverride` (`'A' | 'C' | null`), `currentGroupId`, `currentGroupName`, `isInstructor`, `linkedUserId`, `deposit`, `settlementStatus`, `settledAt`, `settledBy`, `comment`, `claimTokenHash`.
- **`camps/{campId}/groups/{groupId}`**: `name`, `instructorUid`, `instructorName`, `discipline`, `colorHex`, `createdAt`.
- **`camps/{campId}/liftEvents/{eventId}`**: `day`, `timestamp`, `personId`, `personIsInstructor`, `personGroupIdAtTime`, `recordedByUid`, `isGuestLift`, `pricingMode` (`'points' | 'direct_ron'`), `liftId`, `liftName`, `liftType`, `locationName`, `points`, `directCostRon`, `paidDirectlyByParticipant`, `cardId`, `cardType`, `source` (`'mobile_instructor' | 'pwa_instructor' | 'web_admin_manual' | 'excel_import'`), `deleted`, `duplicateWarningId`, `coords`, `createdAt`, `updatedAt`, `updatedByUid`.
- **`camps/{campId}/payments/{paymentId}`**: `participantId`, `day`, `amountRon` (`+` încasare / `-` restituire), `kind`, `method` (`'cash' | 'card' | 'revolut' | 'transfer'`), `createdByUid`, `createdAt`, `note`.
- **`camps/{campId}/cards/{cardId}`**: `serialNumber`, `cardType` (`'A' | 'C'`), `assignedInstructorUid`, `assignedInstructorName`, `pointsBeforeCamp`, `pointsLoadedInCamp`, `pointsAfterCampReal`, `status`, `notes`.
- **`camps/{campId}/cardTransactions/{txId}`**: `kind` (`'bought' | 'introduced'`), `cardType`, `date`, `cardCount`, `pointsPerCard`, `totalPoints`, `costRon`, `comment`.
- **`camps/{campId}/expenses/{expenseId}`**: `kind` (`'other' | 'private_car'`), `date`, `reason`, `amountRon`, `driverName`, `km`, `ratePerKm`, `trips`.
- **`camps/{campId}/liveLocations/{instructorUid}`**: `lat`, `lng`, `accuracyMeters`, `altitudeMeters`, `batteryPercent`, `mode`, `lastLiftName`, `groupName`, `updatedAt`, `activeLocationRequest`.
- **`camps/{campId}/alerts/{alertId}`**: `type` (`'lost_participant' | 'low_points' | 'meetup' | 'emergency'`), `createdByUid`, `createdByName`, `participantId`, `participantName`, `message`, `lat`, `lng`, `status`, `createdAt`, `resolvedAt`.
- **`camps/{campId}/gpxTracks/{trackId}`**: `instructorUid`, `instructorName`, `groupId`, `groupName`, `day`, `storagePath`, `simplifiedPolyline`, `stats`, `detectedLifts` *(urcări detectate din GPX cu status validare față de `liftEvents`)*, `detectedRuns` *(pârtii coborâte, ex. Drumul Roșu, Lupului, Sulinar)*, `associatedParticipantIds`, `startedAt`, `endedAt`, `uploadedAt`.
- **`camps/{campId}/auditLogs/{logId}`**: `actorUid`, `actorName`, `actorRole`, `action`, `entityType`, `entityId`, `before`, `after`, `timestamp`.

---

## 5. Motorul Financiar, Transparență Calcule (`ℹ️`) & Compatibilitate Excel

Toate calculele trăiesc în modulul pur, testat unitar [`calculations.ts`](file:///home/antigravity/pdf-points/packages/shared/src/calculations.ts), validat pe toate cele 6 fișiere Excel reale din 2024:

1. **Cost total participant (`Total RON`)** — cu **4 tarife configurabile per participant** (`A fix`, `C fix`, `A real` redus 20% pt. staff/cazuri speciale, `C real`):
   - Urcări pe **puncte** (Poiana Brașov):
     $$\text{CostPuncte} = \lceil \text{TotalPuncte} \times \text{ROUNDUP}(\text{TarifAplicat},\ 1) \rceil$$
   - Urcări **Ski de Tură (`direct_ron`)**:
     $$\text{CostDirect} = \sum_{\text{paidDirectly} = \text{false}} \text{directCostRon}$$
   - **Ajustări / Compensări manuale per participant** (`+/- RON + motiv`, ex. `-25 RON cască plătită și neluată`, `+100 RON chirie schi`):
     $$\text{TotalRON} = \text{CostPuncte} + \text{CostDirect} + \sum \text{Ajustări}$$
2. **Sold participant (`Balance RON`) & Donații la Check-out**:
   $$\text{Balance} = (\text{Deposit} + \sum \text{Plăți/Restituiri}) - \text{TotalRON} - \text{Donație}$$
   - La Recepție Check-out, când `Balance > 0`, butonul 1-click **„Lasă restul ca Donație”** aduce soldul la `0` (Decontat ✓), păstrează cash-ul în casierie și evidențiază separat totalul donațiilor.
3. **Control Puncte (`Points Control`)**: separat Adult `A` (inclusiv punctele instructorilor!) și Copil `C`, plus reconciliere **per cartelă fizică / instructor**.
4. **Casierie (`Cashier`) & Balanță Tabără (`Money Balance`)**: separă automat plățile `Cash` vs `Card`/`Revolut`, include **calculator de bancnote RON** (`500, 200, 100, 50, 20, 10, 5, 1`) pentru numărarea rapidă a lui `Real Cash`, și calculează profitul/deficitul net al taberei.
5. **Iconițe informative (`ℹ️`) pe fiecare calcul (Admin & Portal Participanți)**:
   - Fiecare cifră calculată din interfață (`Total RON`, `Balance`, `Preț real/punct`, `Points Control`, `Excess/Missing`, `Cash Closing Balance`, `Money Balance`) are o **iconiță `ℹ️`** (tooltip pe desktop, popover/bottom-sheet la tap pe mobil) care afișează **formula exactă și valorile concrete** folosite:
     - Exemplu pe `Total RON`: *„`112 pct` × `4.2 RON/pct` (tarif Adult) = `470.40 RON` → rotunjit în sus (`ROUNDUP`) = **`471 RON`** (+ `75 RON` urcări Ski de Tură prin tabără; `120 RON` plătit direct exclus)”*.
     - Exemplu pe `Balance`: *„Avans `300 RON` + Plăți/Restituiri `+171 RON` − Total `471 RON` = **`0 RON` (Decontat)**”*.
     - Exemplu pe `Points Control`: *„Început (`652`) + Adăugate (`5520`) − Consumate (`4464` participanți + `641` instructori) = **`1067` rest calculat** vs **`1048` real pe cartele** → **`-19 pct` (`-53.83 RON` la `2.83 RON/pct`)**”*.
6. **Import & Export `.xlsx`**: implementat și verificat în [`excel.ts`](file:///home/antigravity/pdf-points/packages/shared/src/excel.ts).

---

## 6. Securitate & Confidențialitate (Portal Participanți cu Email OTP)

> [!IMPORTANT]
> **Garanție de confidențialitate**: Participanții **NU primesc niciodată acces direct la colecția Firestore `participants`**. Toate datele din Portalul Participanților trec exclusiv prin Cloud Functions validate cu un token semnat HMAC, limitat strict la `(campId, participantIds[])` asociate email-ului verificat prin OTP.

```mermaid
sequenceDiagram
    actor P as Participant / Parinte
    participant W as Web Portal (/camp/code)
    participant CF as Cloud Functions v2
    participant FS as Firestore
    participant E as Email Provider (Resend/Brevo)

    P->>W: Deschide link tabara + introduce Email
    W->>CF: POST sendParticipantEmailOtp(campCode, email)
    CF->>FS: Cauta participant cu emailNormalized in tabara
    Note over CF: Raspuns generic indiferent daca emailul exista (anti-enumerare)
    CF->>FS: Salveaza hash OTP (6 cifre, TTL 10 min, max 5 incercari)
    CF->>E: Trimite email cu codul OTP (0 costuri SMS; mock in dev)
    P->>W: Introduce codul de 6 cifre
    W->>CF: POST verifyParticipantEmailOtp(campCode, email, code)
    CF->>FS: Valideaza hash + expirare
    CF-->>W: Returneaza Signed Session Token (strict pt participantIds[])
    W->>CF: POST getParticipantPortalSummary(token)
    CF->>FS: Citeste STRICT datele, urcarile, platile & GPX-urile lui participantIds[]
    CF-->>W: JSON complet (puncte, sold + explicatii ℹ️, trasee GPX, Camp Wrapped)
```

- **Suport multi-copil**: dacă un părinte are 2–3 copii înscriși cu același email, după un singur OTP vede selector între copii + sumar consolidat.
- **Fallback fără email**: adminul/instructorul completează email-ul (1 click) sau recepția generează un **QR one-time de revendicare** (valabil 15 min).

---

## 7. Aplicația Instructori: PWA (Imediat) + Flutter Nativ (Store)

### 7.1 Comparație PWA (`/instructor`) vs Flutter Nativ (`apps/mobile`)

| Funcționalitate | Instructor PWA (React, zero-install) | Flutter Nativ (Android & iOS) |
| :--- | :---: | :---: |
| Urcări 1-tap offline, Guest Lifts, Ski de Tură RON | ✅ Complet (IndexedDB + SW) | ✅ Complet |
| Sold cartele A/C cu auto-scădere & alertă sold mic | ✅ Complet | ✅ Complet |
| Editare zile trecute (până la Lock) + detectare dubluri | ✅ Complet | ✅ Complet |
| Interfață bilingvă RO / EN + backup raport WhatsApp | ✅ Complet | ✅ Complet |
| Hartă Live instructori + Alerte 1-tap + Ping locație | ✅ În foreground (ecran deschis) | ✅ Și în background |
| **Geofencing automat Poiana Brașov** (auto-on/off) | ⚠️ Limitat pe iOS Safari | ✅ Nativ OS (baterie ~0.5%/zi) |
| **Înregistrare GPX continuă cu ecranul închis** | ⚠️ Întrerupt pe iOS în background | ✅ Nativ OS (Drift SQLite) |
| **Silent Push „Caută”** (wake-up precis) | ⚠️ Necesită notificare manuală | ✅ Nativ FCM |

Astfel, **din ziua 1** absolut toți instructorii (inclusiv cei pe iOS care nu vor/nu pot instala din Store) folosesc **Instructor PWA** direct din browser / „Add to Home Screen”, iar instructorii care doresc GPX în background & geofencing folosesc aplicația **Flutter** (ulterior publicată pe Google Play / App Store).

### 7.2 Stack Tehnic Recomandat pentru Flutter (`apps/mobile`)
Da — **`riverpod` + `go_router` + `freezed`** este exact combinația recomandată pentru refacerea `apps/mobile`:
- **`flutter_riverpod` + `riverpod_generator`**: înlocuiește complet `Provider` + `ChangeNotifier` + `safeSetState` din v1; gestionează curat stream-urile Firestore (`StreamProvider`), statusul offline/online și testarea prin overrides.
- **`go_router`**: navigare declarativă + deep links din notificări push (ex. tap pe alerta *„Participant rătăcit”* deschide direct harta la pin-ul respectiv) + guard-uri de autentificare și selecție tabără.
- **`freezed` + `json_serializable`**: modele imutabile cu `copyWith`, egalitate structurală și union types fără boilerplate manual.
- **Completări cheie pentru offline & hărți**:
  - **`drift` (SQLite)**: stocare fiabilă locală pentru mii de trackpoints GPX + coadă de upload `.gpx`.
  - **`flutter_map` + `flutter_map_tile_caching` (FMTC)**: hartă open-source cu tile-uri **OpenStreetMap / OpenSnowMap cache-uite offline** (zero costuri Google Maps API).
  - **`geolocator` + foreground/background service + geofencing nativ** pentru Poiana Brașov și butonul manual `Track Me / Stop Track Me` (Ski de Tură).
  - **`flutter_localizations` + ARB (`app_ro.arb`, `app_en.arb`)**: bilingv RO / EN.

### 7.3 GPX, Validare Automată Urcări, Detecție Pârtii & Strava
La finalul zilei (sau la conectarea pe WiFi), motorul de analiză GPX (`gpxValidation.ts` / oglindit în Dart):
1. **Segmentează traseul în Urcări (Ascents) și Coborâri (Descents)** folosind profilul de altitudine + viteza medie.
2. **Matching automat al instalațiilor (Poiana Brașov)**:
   - Compară coordonatele de start & sosire ale fiecărei urcări GPX cu baza/vârful instalațiilor cunoscute (ex. `Postăvarul Express (C)`, `Capra Neagră (A)`, `Kanzel (B)`, `Ruia (J)`, `Lupului (I)`, `Bradul (D)`, `Stadion (H)` — rază de potrivire ~100m).
3. **Validare încrucișată cu urcările introduse manual (`liftEvents`)**:
   - **Urcare detectată în GPX, lipsă din `liftEvents` (±5 min)** → avertizare vizuală prietenoasă pentru instructor/admin: *„GPX arată o urcare cu Telescaun Ruia (J) la 11:42, neînregistrată manual — vrei să o adaugi pentru grupa ta?”* (cu buton 1-tap de confirmare!).
   - **Urcare introdusă manual fără corespondent în GPX** → marcată ca *„De verificat”* (ajută la prinderea dublurilor sau a selecției greșite de instalație).
4. **Detecție pârtii coborâte (Poiana Brașov)**:
   - Compară fiecare segment de coborâre GPX cu geometriile GeoJSON pre-încărcate ale pârtiilor din Masivul Postăvarul (*Drumul Roșu, Sulinar, Lupului, Kanzel, Ruia, Subteleferic, Bradul, Stadion*).
   - Rezultatul (ex. *„4× Drumul Roșu, 3× Lupului, 2× Sulinar”*) apare în raportul zilei, în **Portalul Participanților** și în **Camp Wrapped**!
5. **Export `.gpx` 1-tap & Upload direct în Strava**: OAuth2 per utilizator via Cloud Functions (cu `AlpineSki` / `Snowboard` / `BackcountrySki` setat automat din `campType`).

---

## 8. Aplicația Web (React + TypeScript)

### 8.1 Panoul Web Admin
1. **Tab 1 — Participanți, Instructori & Puncte (Spreadsheet UI)** + iconițe `ℹ️` cu explicația fiecărui calcul + drawer de detalii pe celulă (toate urcările, avertizări dubluri, validări GPX) + `Import .xlsx` / `Export .xlsx` / `Lock Camp`.
2. **Ecran Dedicat „Recepție / Check-out”**: căutare instantă, progres live (`42 / 58 decontați`), card clar **DE ÎNCASAT / DE RESTITUIT** cu `ℹ️` breakdown complet, selecție `Cash` / `Card` / `Revolut`, confirmare 1-click sincronizată cu Casieria.
3. **Tab 2 — Cartele & Control Puncte**: `Cards bought`, `Cards introduced`, `Inventory points` (`Serial Nr.`, `A`/`C`, `Before`, `Loaded`, `Estimat live`, `After real`, `Diff per cartelă/instructor`) + `Points Control` cu `ℹ️` pe formule.
4. **Tab 3 — Cheltuieli, Transport & Casierie**: `Other Expenses`, `Transportation private cars`, `Cashier` (Cash vs Card/Revolut) și `Money Balance` cu `ℹ️` pe fiecare linie.
5. **Tab 4 — Hartă Live, Alerte & Validare GPX**: poziția live a instructorilor, buton „Caută”, alerte 1-tap, vizualizare trasee GPX cu pârtii detectate și panou de reconciliere *GPX vs Urcări manuale*.
6. **Catalog Global**: Instructori, Sezoane & Tarife, Instalații & geometrii pârtii Poiana Brașov.

### 8.2 Instructor PWA (`/instructor`)
- Mobile-first, instalabil pe Home Screen (iOS & Android), offline-first (IndexedDB + Service Worker), bilingv RO/EN — exact fluxul rapid cu mănuși din Secțiunea 7.1.

### 8.3 Portalul Participanților (`/camp/:campCode`)
- Login Email OTP (0 costuri SMS), dashboard personal cu puncte pe zile, instalații, cost + sold cu **iconițe `ℹ️` explicative**, harta GPX cu **pârtiile coborâte**, export `.gpx`, upload Strava și **„Camp Wrapped”** shareable PNG la final de tabără.

---

## 9. Plan de Implementare pe Faze (Roadmap)

| Faza | Status | Livrabile principale |
| :--- | :---: | :--- |
| **Faza 1 — Fundație & Motor Financiar** | ✅ **Gata** (branch `v2`) | Monorepo `v2`, Firebase Emulator + `pdf-points-de6d9`, `firestore.rules`, `storage.rules`, Cloud Functions OTP scaffold, `@pdf-points/shared` (`calculations.ts` + `excel.ts` validate pe toate cele 6 Excel-uri reale din 2024, 9/9 teste verzi). |
| **Faza 2 — Web Admin Complet + Instructor PWA (React)** | 🔜 **Urmează** | React + Vite PWA + Tailwind + TanStack Table: Auth, Catalog Sezoane/Instructori, Tab 1–3 (Spreadsheet, Check-out Recepție, Cartele & Points Control, Cheltuieli & Casierie) cu **iconițe `ℹ️` pe toate calculele**, Import/Export `.xlsx`, **Instructor PWA (`/instructor`) offline-first RO/EN**. |
| **Faza 3 — Mobile Nativ Instructori (Flutter)** | 📋 Planificat | Rescriere curată `apps/mobile` cu **Riverpod + GoRouter + Freezed + Drift**, offline-first, 1-tap lifts, Guest Lifts, Ski de Tură RON, badge cartele A/C, editare zile trecute, RO/EN, backup WhatsApp. |
| **Faza 4 — Hartă Live, Geofencing, Validare GPX & Strava** | 📋 Planificat | Hartă offline Poiana Brașov (`flutter_map` + cache), Geofencing auto-on/off, `Track Me / Stop Track Me`, „Caută” (FCM), Alerte 1-tap, motor `gpxValidation.ts` (matching instalații + validare urcări manuale + detecție pârtii Postăvarul), Strava OAuth Cloud Functions. |
| **Faza 5 — Portal Participanți & Camp Wrapped** | 📋 Planificat | Email OTP complet (Resend/Brevo + mock dev), fallback QR revendicare, suport multi-copil, Dashboard + `ℹ️` breakdown, Harta GPX + pârtii + Strava Upload, generator „Camp Wrapped” PNG shareable + teste automate Security Rules. |

---

## 10. Decizii Operaționale Confirmate (`dev` / `prod`)

- **Firebase**: folosim **Firebase Emulator Suite** local pentru dezvoltare/teste rapide și putem modifica/testa liber direct și pe proiectul actual **`pdf-points-de6d9`** (fiind în dezvoltare, nefolosit în producție momentan).
- **Integrări externe (Email OTP & Strava)**: configurate prin variabile de mediu (`.env` / Firebase Secrets) cu implementări **mock în `dev`**, gata de conectat la Resend/Brevo și Strava Developer App când ajungem la deploy.

---

## 11. Portabilitate & Pregătire pentru Migrare pe NAS + Docker

Pentru a putea muta oricând backend-ul pe un **NAS personal cu Docker** (ex. Node/Fastify + PostgreSQL / PocketBase + Cloudflare Tunnel) fără a rescrie UI-ul Web, PWA-ul sau aplicația Flutter, aplicăm din start 4 reguli de decuplare:

1. **Repository Pattern strict (`apps/web` & `apps/mobile`)**: nicio componentă UI nu importă direct `cloud_firestore` sau `firebase_auth`; totul trece prin interfețe agnostice (`DataRepository`, `AuthService`, `PortalApiClient`). Implementările concrete (`FirebaseRepository`, `LocalRepository`, ulterior `NasRestApiRepository`) sunt interschimbabile prin DI/config.
2. **Modele JSON agnostice (zero tipuri proprietare Firebase)**: datele sunt string-uri ISO-8601, ID-urile sunt UUID v4 generate pe client; conversia `Firestore Timestamp ↔ ISO string` există exclusiv în adapter-ul Firebase.
3. **Logica de business în `@pdf-points/shared` & servicii pure în `functions`**: motorul financiar, parser/exporter-ul `.xlsx` și logica OTP/Portal/GPX nu depind de `firebase-functions`, putând fi montate direct într-un container Docker (`Fastify`/`Hono`) în ~1–2 zile.
4. **Evenimente append-only + Outbox local**: urcările (`liftEvents`) sunt documente imutabile cu UUID, compatibile atât cu Firestore Offline Cache, cât și cu o coadă locală HTTP (`IndexedDB` / `Drift` SQLite) către un server propriu.

