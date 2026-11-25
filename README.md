# PdF Points v2

Platformă offline-first pentru gestionarea punctelor, cartelelor, costurilor, traseelor GPX și decontărilor din taberele de ski, snowboard, copii și ski de tură (**Poiana Brașov** & alte zone).

> Specificația completă de arhitectură și produs se află în [`docs/architecture_and_spec_v2.md`](docs/architecture_and_spec_v2.md).

## Structura Monorepo

- **`packages/shared`** (`@pdf-points/shared`): tipuri TypeScript, catalogul de instalații Poiana Brașov, motorul financiar (`calculations.ts` validat pe fișierele Excel reale) și parser/exporter `.xlsx`.
- **`apps/web`**: aplicația Web React + TypeScript (Panou Admin tip spreadsheet, Recepție Check-out, Cartele & Control Puncte, Casierie & Money Balance + Portal Participanți cu Email OTP & Camp Wrapped).
- **`apps/mobile`**: aplicația mobilă Flutter (Android & iOS, offline-first, bilingvă RO/EN) pentru instructori pe pârtie (urcări 1-tap, guest lifts, cartele fizice, hartă live cu geofencing Poiana Brașov, GPX & Strava).
- **`firebase/`**: `firestore.rules`, `firestore.indexes.json`, `storage.rules`, configurare **Firebase Emulator Suite** (`firebase.json`) și Cloud Functions v2 (`firebase/functions/`).

## Dezvoltare Locală (`dev` cu Firebase Emulator Suite)

```bash
# 1. Instalare dependențe JS/TS (workspaces)
npm install

# 2. Build & Teste unitare (motor financiar + Excel import/export + Web Admin & PWA)
npm run build
npm test

# 3. Pornire aplicație Web Admin + Instructor PWA local (http://localhost:5173)
npm run web:dev

# 4. Pornire Firebase Emulator Suite local (Auth, Firestore, Functions, Storage, UI)
npm run emulators
```

Configurarea variabilelor de mediu pentru Functions (`dev` folosește mock-uri pentru Email OTP și Strava):

```bash
cp firebase/functions/.env.example firebase/functions/.env
```
