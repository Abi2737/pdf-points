---
description: Reguli de workflow Git și arhitectură clean/modulară pentru repository-ul PdF Points
---

# PdF Points — Workspace Rules

## Branch activ de dezvoltare
- Dezvoltarea activă a aplicației v2 se face pe branch-ul `v2` (nu `main`). Dacă mediul pornește pe `main`, verifică și treci pe `origin/v2` înainte de a inspecta sau modifica codul, cu excepția cazului în care utilizatorul cere explicit alt branch.

## Arhitectură Clean & Modulară — `apps/mobile` (OBLIGATORIU)
Orice cod nou sau modificat în `apps/mobile` TREBUIE să respecte regulile de mai jos (verificate automat prin `dart run tool/check_architecture.dart` și blocate în CI):

1. **Limită maximă 400 linii / fișier** pentru orice fișier `.dart` ne-generat din `lib/`.
   - Nu adăuga niciodată noi bottom sheet-uri, dialoguri, secțiuni mari sau clase helper în fișierul principal al unui ecran; extrage-le în `widgets/`, `sheets/` sau `controllers/`.
2. **Granițe stricte între straturi (Clean Architecture)**:
   - `lib/domain/` — **Pure Dart only**: fără importuri din `package:flutter/`, `dart:ui`, Firebase/Firestore, `data/`, `features/` sau `core/l10n/`.
   - `lib/data/` — singurul loc permis să importe `firebase_*` / `cloud_firestore` și implementările `demo/`. Fiecare repository acoperă un singur domeniu (`AuthRepository`, `UserAdminRepository`, `CampRepository`, `GroupLiftRepository`, `TrackingAlertRepository`).
   - `lib/features/<feature>/` — organizat în ecrane subțiri + subfoldere `widgets/`, `sheets/`, `controllers/`. **Nu importă niciodată `data/` sau pachete Firebase direct** — consumă doar provideri Riverpod și interfețe din `domain/`.
   - `lib/core/` — infrastructură comună (theme, router, validatori, l10n, UI primitives, servicii de platformă).
3. **Riverpod & Stream-uri Firestore granulare**:
   - Nu combina 10 subcolecții Firestore într-un singur stream care re-emite totul la fiecare ping GPS.
   - Folosește `StreamProvider.family` per subcolecție (cu propagare `onError`) și reutilizează același provider pentru tabăra activă ca să eviți dublarea listenerilor.
4. **Localizare unificată (RO/EN)**:
   - Folosește exclusiv `l10nProvider` (`AppLocalizations` generat din `lib/l10n/app_ro.arb` și `lib/l10n/app_en.arb`).
   - Sunt interzise `AppStrings` / `stringsProvider` și ramurile `isRo ? ... : ...` / `AppLang.ro` hardcodate în UI sau validatori.
5. **Teste modulare**:
   - Adaugă/actualizează teste în `apps/mobile/test/` în fișiere organizate pe feature/domeniu (nu re-crea un singur `widget_test.dart` monolitic).
6. **Primitive UI unificate & Guardrails Android native**:
   - Folosește exclusiv `AppSnackBar.instance` din `flutter_core_ui` (niciodată `ScaffoldMessenger.of(...)`).
   - Eliberează `TextEditingController`-ele din modale/dialoguri după animația de închidere (`ModalDisposeScope` sau `addPostFrameCallback`).
   - Păstrează `MainActivity` extinzând `FlutterFragmentActivity` + permisiunea `USE_BIOMETRIC` și fără fișiere `.gradle`/`.gradle.kts` duplicate (verificate automat de `check_architecture.dart`).

Consultă și [apps/mobile/GEMINI.md](apps/mobile/GEMINI.md) pentru harta detaliată a folderelor și convențiile de naming.

## Verificare UI & Vizuală (Hibrid în 2 straturi)
1. **Stratul 1 — Matrice UI & Geometrie + Snapshot-uri PNG locale (la orice modificare UI, rulează și în CI)**:
   - `test/ui/ui_layout_matrix_test.dart` verifică automat: telefon mic (`360×780`), telefon standard edge-to-edge (`412×915` cu inset sistem jos), font mare (`1.3x`), Light & Dark, RO & EN, geometria FAB deasupra Dock-ului, SnackBar deasupra FAB-ului și modale cu tastatura deschisă.
   - Pentru inspecție vizuală PNG locală (gitignored în `test/_visual_snapshots/`):
     ```bash
     cd apps/mobile && flutter test test/ui/ui_layout_matrix_test.dart --dart-define=SAVE_UI_SNAPSHOTS=true
     ```
     Deschide și inspectează vizual PNG-urile generate înainte de predare.
2. **Stratul 2 — Emulator Android / Simulator real (la final de feature UI major sau la cererea utilizatorului)**:
   - Refolosește orice emulator/dispozitiv deja pornit sau lansează `Pixel_9_API_35` (Android API 35 edge-to-edge), rulează aplicația în mod Demo, capturează ecrane reale (`adb exec-out screencap -p`) și inspectează-le vizual.

## Verificare obligatorie înainte de commit & push
Înainte de orice commit care atinge `apps/mobile`, rulează și verifică să treacă toate 3 comenzile:
```bash
cd apps/mobile && dart run tool/check_architecture.dart && flutter analyze --no-fatal-infos && flutter test
```

## Git Commit & Push după modificări de cod
- După orice modificare de cod finalizată și verificată (teste / build / analyze / architecture check trecute), fă automat `git add`, `git commit` (cu mesaj clar, tip Conventional Commits, ex. `feat(mobile): ...`, `fix(mobile): ...`, `refactor(mobile): ...`) și `git push` pe branch-ul curent, fără să mai întrebi utilizatorul.
- Excepții: nu face commit/push dacă utilizatorul a cerut explicit să nu faci asta, dacă testele/build-ul/check-urile pică, sau dacă modificările conțin fișiere temporare/secrete.
