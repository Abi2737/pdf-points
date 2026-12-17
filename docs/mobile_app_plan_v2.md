# Plan de Implementare — Aplicația Mobilă Instructori (`apps/mobile`, Flutter)

> [!TIP]
> **De ce e decizia corectă să începem cu aplicația mobilă:**
> - Aduce valoare imediată pe pârtie (offline-first pentru instructorii străini, sold cartele, hartă live, GPX, alerte 1-tap) **fără să forțeze recepția să renunțe la Excel-ul lor actual**.
> - La finalul zilei, instructorul poate trimite cu 1 tap **raportul clasic pe WhatsApp** (exact în formatul pe care recepția îl introduce deja în Excel), în timp ce datele se sincronizează automat în cloud — astfel, când revenim la Web Admin, îl putem croi exact 1-la-1 după Excel-ul lor, având deja date reale din teren!

---

## 1. Stack Tehnic & Principii Arhitecturale (`apps/mobile`)

- **SDK**: Flutter 3.50 / Dart 3.14 (păstrăm config-ul existent `android/`, `ios/`, `assets/images/` cu logo-ul și iconițele de instalații + `firebase_options.dart` pentru `pdf-points-de6d9`).
- **State & Navigare**: `flutter_riverpod` + `go_router` (suport deep-linking din notificări push/alerte și guard-uri curate pe Auth/Camp).
- **Modele**: `freezed` + `json_serializable` — aliniate 1-la-1 cu schema v2 din [`packages/shared/src/types.ts`](file:///home/antigravity/pdf-points/packages/shared/src/types.ts) (ISO-8601 dates, UUID v4 generat pe client).
- **Offline-First & NAS-Ready (Repository Pattern)**:
  - Niciun widget/provider nu apelează direct `FirebaseFirestore` — totul trece prin interfețe curate (`AuthRepository`, `CampRepository`, `LiftEventRepository`, `CardRepository`, `LocationRepository`, `GpxRepository`).
  - Implementări: **`Firebase*Repository`** (cu Firestore offline persistence nativă + Emulator/prod `pdf-points-de6d9`) + **`LocalDemoRepository`** (pentru testare instantă fără cont/net, cu cele 3 tabere demo). Ulterior se poate adăuga `NasRestApiRepository` fără modificări în UI.
- **Stocare GPX (Offline → Firebase Storage)**: în timpul zilei pe pârtie, coordonatele se scriu incremental într-un fișier local pe telefon (`path_provider`, zero pierderi dacă se închide aplicația), iar la finalul zilei / pe WiFi fișierul `.gpx` se urcă direct în **Firebase Storage** (+ metadate & polyline în **Firestore `gpxTracks`**, ~15 MB/tabără — gratis în cota de 5 GB și ușor de accesat de participanți pentru Strava, cu opțiune de ștergere după tabără).
- **Hartă & Cache Offline**: **`flutter_map`** + cache local pe disc pentru tile-urile OpenStreetMap / OpenSnowMap din Poiana Brașov (zero costuri Google Maps API).
- **Bilingv**: `flutter_localizations` + ARB (`RO` / `EN`) cu comutare instantă din Setări.

### Structura `apps/mobile/lib/`

```text
apps/mobile/lib/
├── main.dart                     # Bootstrap Firebase + Riverpod ProviderScope + Drift
├── app.dart                      # MaterialApp.router (GoRouter, theme spruce-teal, RO/EN)
├── core/
│   ├── constants/                # Poiana Brasov lifts, geofence (45.5815, 25.5535, 4.2km), piste GeoJSON
│   ├── l10n/                     # app_ro.arb, app_en.arb + helper acces
│   ├── router/                   # app_router.dart (auth, select-camp, shell 4 tab-uri)
│   └── theme/                    # Tema alpine spruce (#2B5454), contrast ridicat pt soare/zapada
├── domain/
│   ├── models/                   # Freezed: Camp, Participant, SkiGroup, LiftEvent, SkiCard, LiveLocation, CampAlert, GpxTrack
│   └── repositories/             # Interfete agnostice (zero importuri Firebase!)
├── data/
│   ├── local/                    # Drift SQLite (gpx_points, gpx_sessions, sync_meta)
│   ├── firebase/                 # Implementari Firebase*Repository (Firestore offline + Storage + FCM)
│   └── demo/                     # LocalDemoRepository (pentru testare rapida fara Firebase)
├── services/
│   ├── location_service.dart     # Geofencing Poiana, Mod Hibrid Economic, Track Me (Ski Tura), GPX High-Acc
│   ├── gpx_analyzer.dart         # Segmentare urcari/coborari, matching instalatii & partii, validare vs liftEvents
│   ├── gpx_exporter.dart         # Generare XML .gpx standard + share + Strava upload trigger
│   └── whatsapp_report.dart      # Formatare raport zilnic exact pe structura receptiei
└── features/
    ├── auth/                     # Login Email/Parola + Google + Join Camp (cod tabara)
    ├── group/                    # Tab 1: Grupa Mea, 1-tap Add Lift, Guest Lift, Ski Tura RON, Card Badges, WhatsApp Report
    ├── map/                      # Tab 2: Harta Live Poiana (cache offline), Alerte 1-tap, Buton "Cauta"
    ├── gpx/                      # Tab 3: Inregistrare GPX, Track Me, Validare urcari manuale, Partii, Strava
    └── settings/                 # Tab 4: Limba RO/EN, Mod GPS/Baterie, Descarca harta offline, Mod Demo/Firebase, Logout
```

---

## 2. Etapele de Implementare (Milestones)

### Etapa M1 — Fundație Curată, Modele, Navigare & Auth (RO/EN)
- **Obiectiv**: Înlocuim codul v1 cu o fundație curată, testabilă, care compilează fără warning-uri pe Android & iOS.
- **Livrabile**:
  - Actualizare `pubspec.yaml` (`flutter_riverpod`, `go_router`, `freezed`, `json_serializable`, `drift`, `flutter_map`, `geolocator`, `connectivity_plus`, `share_plus`, `uuid`).
  - Modelele Freezed + interfețele Repository + `Firebase*Repository` (cu Firestore persistence activată) + `LocalDemoRepository` (cu taberele Adulți, Copii A+C, Ski de Tură).
  - Bilingv **RO / EN** + temă cu contrast bun pentru lizibilitate în soare pe pârtie.
  - Ecranele: **Login**, **Selectează / Intră în Tabără (cod)** și **Shell-ul principal cu 4 tab-uri** (Grupa Mea, Hartă, GPX, Setări).
- **Verificare**: `flutter analyze` curat + teste unitare pentru modele, serializare JSON și navigare.

### Etapa M2 — Fluxul Core pe Pârtie (Offline-First, Urcări 1-Tap, Cartele A/C & Raport WhatsApp)
- **Obiectiv**: Aplicația devine **100% utilizabilă în tabără** pentru orice instructor (chiar și complet fără net, pe Airplane Mode!).
- **Livrabile**:
  - **Ecran Grupa Mea**:
    - Banner discret de sincronizare (`Online` / `Offline • X urcări locale`);
    - Selector de zi de schi (editare/ștergere proprii urcări și pe zilele trecute, blocat automat când `camp.status == locked`);
    - **Badge-uri sold estimat cartele fizice (`A` / `C`)** cu auto-scădere și avertizare portocalie la `< 20 pct`;
    - Lista elevilor cu buton rapid de apelare `tel:`, gestionare grupă (adaugă/mută elev) și tap pentru istoric detaliat.
  - **Sheet „+ Adaugă Urcare” (optimizat pentru mănuși)**:
    - Grid cu iconițele reale ale instalațiilor Poiana Brașov (reține ultima selecție);
    - **Tab „Altă zonă (RON)”** pentru Ski de Tură + bifă *„Plătit direct de participant”*;
    - Pre-selecție rapidă grupă + instructor;
    - **„+ Participant din altă grupă” (Guest Lift)** — căutare instantă în cache-ul local, fără să-l mute din grupa lui;
    - Override opțional de cartelă (când împrumuți cartela altui instructor);
    - **Detectare automată dubluri (`< 3 min`)** chiar și offline.
  - **Raport Zilnic & Share WhatsApp 1-tap**: rezumat clar pe grupă (+ secțiune separată pentru Guest Lifts taxate de pe cartela ta), copiat/partajat direct pe WhatsApp pentru recepție!
- **Verificare**: Teste unitare pe auto-scădere cartele, detectare dubluri, calcul raport WhatsApp + widget tests pe fluxul de adăugare urcare.

### Etapa M3 — Hartă Live Poiana Brașov, Economie Baterie, Geofencing & Alerte 1-Tap
- **Obiectiv**: Instructorii se văd pe hartă când vor să se întâlnească sau când se rătăcește un participant, cu consum minim de baterie la frig.
- **Livrabile**:
  - **Hartă `flutter_map`** cu strat **OpenSnowMap (pârtii + instalații Poiana Brașov)** + buton în Setări **„Descarcă harta Poiana Brașov offline (~20 MB)”**.
  - **Location Engine**:
    - **Geofencing automat Poiana Brașov** (auto-start la intrare în zonă, auto-stop la plecare);
    - **Toggle manual `Track Me / Stop Track Me`** pentru **Ski de Tură** (în afara Poienii);
    - **Mod Hibrid Economic (default)**: ping la 2–3 min sau >150m + ping gratuit la fiecare urcare bifată + pauză când stă pe loc;
    - **Setări per instructor**: alegere între *Economic* și *Continuu GPX (acuratețe mare)*.
  - **Buton „Caută” (Request Location)** pe pin-ul altui instructor (boost precizie temporar 10 min + afișare baterie & ultima instalație).
  - **Alerte 1-Tap**: *Participant rătăcit (+ selecție nume)*, *Fără puncte pe cartelă*, *Întâlnire la mine*, *Urgență* → pin pe hartă + notificare push (FCM).
- **Verificare**: Teste unitare pentru geofence Poiana Brașov, logică throttling baterie și alert payload + configurare permisiuni Android/iOS.

### Etapa M4 — GPX Offline (Drift SQLite), Validare Automată Urcări/Pârtii & Strava
- **Obiectiv**: Înregistrare GPX fiabilă offline + validare inteligentă față de urcările manuale + detecție pârtii coborâte + export/upload Strava.
- **Livrabile**:
  - Stocare trackpoints în **Drift SQLite** (rezistent la închiderea aplicației / lipsă semnal) + simplificare Douglas-Peucker + generare `.gpx` standard + upload automat în Firebase Storage pe WiFi.
  - **Motor `GpxAnalyzer` (Poiana Brașov)**:
    - Segmentează traseul în **Urcări** vs **Coborâri**;
    - Potrivește urcările GPX cu stațiile jos/sus ale instalațiilor Poiana Brașov și le compară (±5 min) cu `liftEvents` manuale → notifică instructorul: *„GPX arată o urcare cu Ruia (J) la 11:42 nebifată manual — adaugă pentru grupă?”* (1 tap!);
    - Detectează pârtiile coborâte (*Drumul Roșu, Sulinar, Lupului, Kanzel, Ruia, Subteleferic, Bradul, Stadion*).
  - **Ecran GPX / Traseu**: vizualizare traseu pe hartă, statistici (km, diferență de nivel, viteză max, lista pârtiilor), **Export/Share `.gpx` 1-tap** și **Upload direct Strava** (OAuth via Cloud Functions, cu mock în `dev`).
- **Verificare**: Teste unitare cu trasee sintetice Poiana Brașov (verifică segmentarea urcare/coborâre, potrivirea instalației, detecția urcării uitate și generarea XML `.gpx` valid).

### Etapa M5 — Polish, Permisiuni Native & Build Testabil pe Telefon
- **Obiectiv**: Aplicația e gata de testat real pe telefonul tău Android și/sau iOS!
- **Livrabile**:
  - Configurare completă `AndroidManifest.xml` și `ios/Runner/Info.plist` (permisiuni locație, background location, notificări, URL launcher pentru `tel:` și Strava OAuth callback).
  - Build debug **`.apk`** verificat din cloud (plus verificare `flutter analyze` & `flutter test` 100% verde) + push pe `Abi2737/pdf-points` (`branch: v2`).
  - Plan clar de testare pe telefon (inclusiv test în Airplane Mode!).

---

## 3. Puncte Scurte de Confirmat înainte de Etapa M1

1. **Păstrăm un „Mod Demo (Offline, fără login)”** accesibil printr-un buton discret pe ecranul de Login, astfel încât să poți testa imediat aplicația pe telefon/simulator chiar înainte de a crea conturi de test în Firebase? *(Recomandat: **Da** — accelerează enorm testarea!)*
2. **Design & Ergonomie**: Preferi **Light Mode cu contrast mare** (cel mai ușor de citit în soare puternic pe zăpadă) ca implicit + opțiune Dark Mode în Setări? *(Recomandat: **Da**!)*
3. **Pornim imediat cu Etapa M1 + M2** (astfel încât după primul sprint să ai deja o aplicație Flutter complet funcțională pentru fluxul zilnic pe pârtie + raport WhatsApp, gata de tras pe telefon)?
