# PdF Points v2 — Rezumat Modificări & Ghid de Testare Manuală

> **Interval acoperit:** toate modificările realizate pe branch-ul `v2` (`apps/mobile`) de la commit-ul `6cfa745` (`chore(mobile): add 2-layer UI layout matrix, snapshot helper, and native guardrails`) până la `5b729ae` (inclusiv).
> **Stare verificare automată:** `check_architecture.dart` (0 încălcări în 191 fișiere), `flutter analyze --no-fatal-infos` (0 erori, 0 warning-uri), `flutter test` (101/101 teste trecute), `flutter drive` pe `Pixel_9_API_35` (38/38 ecrane & modale trecute), `flutter build apk --debug` (curat, 0 warning-uri KGP).

---

## 1. Ce s-a făcut (pe commit-uri)

### Commit 1 — `28e38b1`: Curățenie tehnică, paritate ARB & migrare Android Built-in Kotlin
- **Verificare automată de paritate ARB (`Regula 9: arb-l10n-parity`)** în `apps/mobile/tool/check_architecture.dart`:
  - Blochează automat în CI și local orice cheie lipsă între `app_ro.arb` și `app_en.arb`, orice valoare goală și orice diferență de placeholder-e ICU (`{count}`, `{name}` etc.).
- **Migrare Android la Built-in Kotlin & actualizare plugin-uri**:
  - Eliminat plugin-ul vechi `kotlin-android` din `apps/mobile/android/app/build.gradle.kts`, curățat workaround-ul vechi din `android/build.gradle.kts`, păstrat pin-ul Kotlin `2.4.20` în `android/settings.gradle.kts`.
  - Actualizat `file_picker` la `^13.6.3` (adaptat apelul în `import_excel_camp_sheet.dart` la noul API `FilePicker.pickFiles` + `file.readAsBytes()`), `share_plus` la `^13.3.1` și `package_info_plus` la `10.2.2`.
  - Rezultat: `flutter build apk --debug` construiește curat fără warning-urile vechi KGP / Kotlin.
- **Audit reguli Firebase (`firebase/firestore.rules` & `firebase/storage.rules`)**:
  - Verificat că regula `users/{uid}` protejează deja atât `resource.data`, cât și `request.resource.data` pentru câmpurile `blocked` și `deactivated`. Nu a fost necesară nicio modificare de permisiuni.

---

### Commit 2 — `7589a0f`: Audit UI complet (Stratul 1) & reparații Dark Mode / ecrane mici
- **Extindere matrice UI automată** cu 2 suite noi sub `apps/mobile/test/ui/`:
  - `ui_auth_camps_matrix_test.dart`: `LoginScreen` (Login + Register + erori validare + tastatură), `PendingActivationScreen` (toate cele 5 stări: cod, așteptare, respins, blocat, dezactivat), `SelectCampScreen`, `CampDetailScreen`, `CreateCamp`, `ImportExcel`, `EditCamp`.
  - `ui_modals_map_users_matrix_test.dart`: `PersonLiftsSheet` (Page 0 & Page 1 + tastatură), `WhatsAppSummarySheet`, `EditProfileSheet`, `ManageUsersScreen` (toate cele 4 tab-uri), `MapAlertsScreen`, 1-Tap Alerts Composer (Overview + Detail), `GpxTrimSheet`, `OfflineMapSheet`.
  - Testare pe `360×780` cu font `1.3x` (Dark Mode RO) și `412×915` edge-to-edge (Light Mode EN).
- **Bug-uri vizuale găsite și reparate din inspectarea celor 38 de snapshot-uri PNG:**
  1. **`LoginScreen` (`RO | EN` peste titlu):** mutat selectorul de limbă într-un rând fix deasupra zonei scrollabile, ca să nu se mai suprapună peste „PdF Points” când tastatura e deschisă pe ecrane mici.
  2. **`CampInfoCard` (`Cod i...` trunchiat):** reorganizat codul de invitație pe 2 linii (etichetă sus, cod mascat + ochi + Copiază jos) ca să nu se mai taie pe `360px` cu font mare.
  3. **Contrast slab în Dark Mode:** înlocuit `AppTheme.sprucePrimary` hardcodat (verde închis invizibil pe fundal negru) cu `AppTheme.accentPrimary(context)` / `AppTheme.onAccentPrimary(context)` în:
     - `PersonLiftsSheet` & `PersonLiftEventTile`
     - `WhatsAppSummarySheet`
     - `AddLiftStep1SelectLift`
     - `ImportExcelCampSheet`
     - Harta live, controalele laterale, bara GPX (`Rec GPX` / `Locație` / `Alerte`), `GpxTrimControls` și `AlertsComposer`.

---

### Commit 3 — `5dd5e9d`: Hartă offline Poiana Brașov, `GpxAnalyzer` (pârtii + urcări lipsă) & flag `DEMO_MODE`
- **Cache offline pe disc pentru harta Poiana Brașov (`flutter_map`)**:
  - `lib/domain/logic/poiana_tile_math.dart` (Pure Dart): calcul Web Mercator XYZ pentru perimetrul Poiana Brașov & Postăvarul (zoom `13–16`, strat OpenStreetMap + strat pârtii OpenSnowMap).
  - `lib/core/services/map/offline_map_cache_io.dart` (+ stub Web): salvează tile-urile pe disc (`poiana_tile_cache_v2`), le servește instant offline în `PoianaDiskCachedTileProvider`, reia descărcarea fără să re-descarce tile-urile deja salvate și permite ștergerea completă a cache-ului.
  - **UI în Setări (`Pârtie & Tarife` → `Hartă Poiana Brașov offline`)**: afișează dimensiunea în MB / numărul de tile-uri salvate și deschide modalul cu bară de progres, buton de anulare și buton de ștergere cache.
- **Motor `GpxAnalyzer` pentru Poiana Brașov (Pure Dart + UI în `GpxTrimSheet`)**:
  - `poiana_geo_corridors.dart` + `gpx_analysis_models.dart` + `gpx_analyzer.dart`:
    - Segmentează traseele GPX în **urcări (instalații)** și **coborâri (pârtii)** cu filtrare de zgomot GPS și eliminarea platourilor de așteptare.
    - Identifică pârtiile coborâte (*Drumul Roșu, Sulinar, Lupului, Kanzel, Ruia, Subteleferic, Bradul, Stadion*) cu cod de culoare pe dificultate (albastru / roșu / negru).
    - Potrivește urcările GPX cu instalațiile Poiana Brașov și le compară (±5 min) cu `liftEvents` bifate manual → afișează o **sugestie 1-tap** (*„GPX arată o urcare cu Ruia (J) la 11:42 nebifată manual — adaugi pentru grupă?”*) care adaugă urcarea pentru întreaga grupă cu un singur tap.
- **Suport `--dart-define=DEMO_MODE=true`** în `lib/main.dart`:
  - Implicit este `false` (comportamentul normal de producție cu Firebase).
  - Când rulezi cu `--dart-define=DEMO_MODE=true`, aplicația pornește direct în Mod Demo 100% offline, fără să inițializeze sau să atingă datele reale din Firebase.
- **Teste unitare noi:** `test/domain/poiana_tile_math_and_cache_test.dart` și `test/domain/gpx_analyzer_test.dart` (trasee sintetice Poiana Brașov).

---

### Commit 4 — `5b729ae`: Tur vizual automat `integration_test` pe emulator real + 6 bug-uri reale reparate
- **Adăugat `integration_test` complet (`DEMO_MODE=true`)**:
  - `test_driver/integration_test.dart`, `integration_test/demo_visual_tour_helpers.dart`, `integration_test/demo_visual_tour_test.dart`.
  - Navighează automat după `Key` (fără coordonate fragile și fără deep link-uri în producție) prin **38 de ecrane/modale/stări** pe emulator real Android 15 (`Pixel_9_API_35`), salvând capturi GPU reale.
- **Cele 6 bug-uri reale descoperite pe emulatorul Android 15 și reparate imediat:**
  1. **[CRITIC] Tile-uri OpenStreetMap blocate cu `403 Access blocked`:** Varnish-ul OSM bloca `User-Agent`-ul care conținea cuvântul `Offline`. Schimbat `User-Agent` la `PdFPoints/2.0 (+https://pdf-camps.ro)` + protecție să nu cache-uim niciodată răspunsuri cu header `x-blocked`.
  2. **Bottom sheet-urile (`EditProfile`, `ManageInstructors`, `ManageManagers`) se deschideau *sub* Floating Glass Dock:** adăugat `useRootNavigator: true` pe toate cele 3 `showModalBottomSheet`.
  3. **SnackBar-ul Undo plutea peste textul din `Raport WhatsApp`:** adăugat `AppSnackBar.instance.clear()` la deschiderea modalelor (`WhatsAppSummarySheet`, `CreateCamp`, `EditCamp`, `AddStudent`, `EditProfile`, `ManageInstructors`, `ManageManagers`).
  4. **`Create New Camp` deschidea tastatura automat și ascundea butonul `Create Camp`:** eliminat `autofocus: true`, astfel încât tot formularul și butonul de salvare sunt vizibile imediat.
  5. **Texte tăiate cu `...` pe telefoane standard:** scurtat `liftUnverifiedTodayHint` (*„Neverificat azi · apasă pe puncte”*) și `pendingCampCodeLabel` (*„Cod tabără (ex. pdf2027)”*) în RO și EN.
  6. **Transparență excesivă pe bara GPX din Hartă în Dark Mode:** crescut opacitatea fundalului la `0xF5132020` pentru contrast clar peste harta luminoasă.

---

## 2. Ce să testezi TU manual și CUM

Mai jos sunt exact lucrurile pe care merită să le verifici pe **telefonul tău fizic (Pixel 10)** — mai ales ce depinde de hardware real, rețea, tastatură reală, GPS, fișiere locale și Firebase live.

### Pregătire — Cum pornești aplicația

1. **Testare rapidă fără să atingi datele reale din Firebase (Mod Demo):**
   ```bash
   cd apps/mobile
   flutter run --dart-define=DEMO_MODE=true
   ```
2. **Testare normală cu contul tău real Firebase:**
   ```bash
   cd apps/mobile
   flutter run
   ```

---

### Checklist de testare manuală (9 scenarii)

#### 1. Harta Poiana Brașov & Cache Offline (cel mai important feature nou!)
- **Pași:**
  1. Intră pe tab-ul **Hartă**. Verifică că se încarcă rapid harta reală **Poiana Brașov** + stratul colorat de pârtii (albastru/roșu/negru), **fără** niciun tile cu mesaj de eroare/403.
  2. Mergi în **Setări → Pârtie & Tarife → Hartă Poiana Brașov offline**.
  3. Apasă **Descarcă harta Poiana Brașov offline** și urmărește bara de progres până la final (aprox. 506 tile-uri, ~10–20 secunde pe Wi-Fi).
  4. **Activează Modul Avion** pe telefon (Wi-Fi + date mobile OFF).
  5. Închide complet aplicația și redeschide-o, apoi mergi în **Hartă** și dă zoom/pan peste Poiana Brașov & Postăvarul (zoom 13–16).
  6. Reîntoarce-te în **Setări → Hartă Poiana Brașov offline** și testează butonul **Șterge cache-ul offline**.
- **Ce trebuie să vezi:**
  - În Modul Avion, harta Poiana Brașov + pârtiile se încarcă instant de pe disc.
  - Dimensiunea în MB și numărul de tile-uri se actualizează corect după descărcare și revin la 0 după ștergere.

#### 2. Dark Mode & Light Mode (contrast și lizibilitate)
- **Pași:**
  1. În **Setări**, activează **Mod Întunecat (Dark Mode)**.
  2. Parcurge pe rând: **Grupa Mea** → tap pe un elev (**PersonLiftsSheet**) → **Raport WhatsApp** → **+ Urcare** (toate cele 4 tab-uri: Telecabină, Gondolă, Telescaun, Teleschi) → **Hartă** (butoanele laterale + bara `Rec GPX | Locație | Alerte`) → **Alerte & Coordonare**.
  3. Re-testează aceleași ecrane pe **Light Mode** (inclusiv în lumină puternică / exterior, dacă ai ocazia).
- **Ce trebuie să vezi:**
  - Niciun text sau iconiță verde-închis pe fundal închis; toate accentele sunt vizibile clar în turcoaz/mint (`#3CC6B7`) în Dark Mode și verde brad (`#194D49`) în Light Mode.

#### 3. Modale deasupra Dock-ului & Curățare SnackBar
- **Pași:**
  1. În **Grupa Mea**, adaugă o urcare (apăsând **+ Urcare** → **Continuă** → **Salvează**).
  2. Verifică că SnackBar-ul (`Urcare salvată pentru X persoane [Anulează]`) stă **deasupra** butonului `+ Urcare`.
  3. Cât timp SnackBar-ul e încă pe ecran, apasă imediat **Raport** (WhatsApp).
  4. Mergi în **Setări** → apasă creionul de editare profil (**Editează datele de profil**).
  5. Intră într-o tabără (ca Admin/Responsabil) → **Gestionează instructori** / **Gestionează responsabili**.
- **Ce trebuie să vezi:**
  - SnackBar-ul dispare automat când deschizi **Raport WhatsApp** (nu mai acoperă textul raportului).
  - La **Editează datele de profil** și la sheet-urile de staff, **bara de navigare de jos (Floating Glass Dock) NU mai apare peste/sub modal** — modalul acoperă curat toată baza ecranului.

#### 4. Creare Tabără & Import Excel `.xlsx` (plugin `file_picker` v13)
- **Pași:**
  1. Ca Admin/Responsabil, pe tab-ul **Tabere**, apasă **+** → **Creează tabără manual**.
  2. Verifică că nu sare tastatura peste butonul **Creează tabăra** la deschidere.
  3. Apasă **+** → **Importă tabere din Excel (.xlsx)** → selectează un fișier `.xlsx` real din telefon.
  4. Testează și **Editare tabără** + afișarea/copierea **Codului de invitație** (verifică că nu se taie textul „Cod invitație”).
- **Ce trebuie să vezi:**
  - Picker-ul de fișiere `.xlsx` se deschide normal (fără crash-uri după upgrade-ul la `file_picker` v13), parsează tabăra și afișează previzualizarea.

#### 5. GPX Recording, Trim, Pârtii & Export Strava
- **Pași:**
  1. În **Hartă**, apasă **Rec GPX** (în Mod Demo poți simula dacă n-ai GPS în interior, sau pe telefon real ieși 2 minute afară / plimbare scurtă).
  2. Oprește înregistrarea (**Stop GPX**) ca să se deschidă **Trim & Salvare GPX (Strava)**.
  3. Mișcă sliderele Start/Finish din waveform și apasă **Salvează & Share .gpx**.
  4. *(Opțional, pe pârtie în Poiana Brașov)* După o urcare + coborâre reală, verifică în `GpxTrimSheet` cardurile **Pârtii detectate** și **Urcare GPX nebifată manual** (+ butonul **Adaugă pentru grupă**).
- **Ce trebuie să vezi:**
  - Share sheet-ul nativ Android primește fișierul `.gpx` valid (poți alege Strava / WhatsApp / Files — verifică că `share_plus` v13 merge impecabil).

#### 6. Puncte instalații (azi) & Confirmare retroactivă
- **Pași:**
  1. În **Setări → Puncte instalații (azi)**, modifică punctele unei instalații sau apasă **Confirmă**.
  2. Deschide apoi **Grupa Mea → + Urcare** și verifică subtitrările instalațiilor.
- **Ce trebuie să vezi:**
  - Instalația neconfirmată afișează complet `Neverificat azi · apasă pe puncte` (fără `...`).
  - Instalația confirmată afișează `Confirmat de <Numele tău>`.

#### 7. Schimbare limbă RO ↔ EN (`Z1` vs `D1`)
- **Pași:**
  1. În **Setări**, comută limba `RO → EN` și revino pe **Grupa Mea**, **Tabere**, **Hartă**, **Setări**.
  2. Verifică chip-urile de zile (`Z1 · 14.01` / `TOTAL Z1` în RO vs `D1 · 14.01` / `TOTAL D1` în EN) și toate textele noi (*Offline Poiana Brașov map*, *Unverified today · tap points*).
- **Ce trebuie să vezi:**
  - Niciun text amestecat română/engleză.

#### 8. Validare numere de telefon internaționale & autentificare (pe Firebase real)
- **Pași:**
  1. În **Editează datele de profil** sau **Elev nou**, testează atât un număr românesc (`0744123456`) cât și unul străin (`+491701234567`, `+447700900123`).
  2. Pe build-ul cu Firebase real, testează **Sign in with Google**, **Email/Parolă** și **Amprentă / Face ID** din Setări (biometria necesită senzorul fizic al telefonului).

#### 9. Font mare din Android Accessibility (test de rezistență)
- **Pași:**
  1. În **Setări Android → Afișaj → Dimensiune afișaj și text**, mărește fontul cu 1–2 trepte (~1.2–1.3x).
  2. Deschide **Grupa Mea**, **Detalii Tabără**, **+ Urcare**, **Setări** și **Hartă offline**.
- **Ce trebuie să vezi:**
  - Zero benzi galben-negre de `RenderFlex overflow` și zero butoane tăiate sau imposibil de apăsat.

---

## 3. Comenzi rapide de verificare automată (pentru viitor)

```bash
# 1. Poarta completă înainte de orice commit (arhitectură + ARB + analyze + 101 teste + APK)
cd apps/mobile && dart run tool/check_architecture.dart && flutter analyze --no-fatal-infos && flutter test && flutter build apk --debug

# 2. Stratul 1 — Regenerare snapshot-uri PNG locale (test/_visual_snapshots/)
cd apps/mobile && flutter test test/ui/ --dart-define=SAVE_UI_SNAPSHOTS=true

# 3. Stratul 2 — Tur vizual complet (38 ecrane/modale) pe emulator sau telefon conectat (Mod Demo)
cd apps/mobile && flutter drive --driver=test_driver/integration_test.dart --target=integration_test/demo_visual_tour_test.dart -d <device-id> --dart-define=DEMO_MODE=true
```
