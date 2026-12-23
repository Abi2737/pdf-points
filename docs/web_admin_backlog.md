# PdF Points v2 — Web Admin & Participant Portal Backlog

Acest document păstrează centralizat toate cerințele confirmate pentru **aplicația Web (`apps/web`)**, astfel încât nicio funcționalitate discutată în timp ce dezvoltăm aplicația mobilă/PWA să nu se piardă.

---

## 1. Administrare Utilizatori & Securitate (Web Admin)
- [ ] **Conturi fără cod de tabără (vizualizare, curățare & aprobare excepțională de Admin)**
  - În aplicația mobilă/PWA, conturile noi care nu au introdus un cod valid de tabără (`active: false` și `requestedCampId == null`) sunt **complet ascunse** peste tot (anti-spam).
  - În **Web Admin** (strict pentru `role == 'admin'`), adăugăm un tab/filtru dedicat **„Conturi fără cod / Nevalidate”** unde Adminul poate:
    - vedea lista conturilor `active == false && requestedCampId == null` (email, nume, data creării);
    - șterge/curăța conturi abandonate sau de spam;
    - aproba excepțional un cont fără cod (și asigna opțional rolul `instructor` / `camp_manager` / `admin`).
- [ ] **Conturi blocate (participanți / abuz): ștergere definitivă inclusiv din Firebase Auth**
  - În aplicația mobilă (`Setări → Instructori, roluri & aprobări → tab Blocate`), Adminul poate deja vedea conturile `blocked: true`, le poate **debloca** (`blocked: false`, revenind la status neverificat) sau poate șterge profilul Firestore (`users/{uid}` + `phoneLookup`).
  - În **Web Admin** (strict pentru `role == 'admin'`), adăugăm și **ștergerea definitivă completă** (atât din **Firebase Auth**, cât și din Firestore `users/{uid}` + `phoneLookup`, prin Cloud Function cu Firebase Admin SDK).
- [ ] **Audit & Undo complet per instructor (protecție pentru înrolare directă `allowDirectInstructorJoin`)**
  - Pentru taberele care activează **Înrolare directă instructori** (fără aprobare manuală), Web Admin va include un panou dedicat per tabără & per `actorUid`: **„Anulează toate modificările lui [Instructor X]”** (cu preview al numărului de elemente afectate + confirmare):
    - soft-delete / ștergere pentru toate `liftEvents` cu `recordedByUid == uid`;
    - ștergere pentru toți `participants` adăugați de acel instructor (`addedByInstructor == true && createdByUid == uid`);
    - ștergere pentru toate `groups` create de acel instructor (`instructorUid == uid`), mutând eventualii participanți rămași pe neasignați;
    - restaurare automată a modificărilor făcute pe participanții existenți (mutări între grupe, modificări de telefon sau comentarii) din snapshot-urile `before` salvate în `camps/{campId}/auditLogs` (`PARTICIPANT_ASSIGNED`, `PARTICIPANT_REMOVED_FROM_GROUP`, `PARTICIPANT_DETAILS_UPDATED`);
    - ștergere `gpxTracks` / `alerts` / `liveLocations` ale acelui `uid` + eliminare din `camps/{campId}.instructorIds` + opțiune 1-click **„Blochează contul”** (`blocked: true`).
- [ ] **Management complet roluri & cereri de activare**
  - Coadă unificată de cereri cu cod de tabără (`active == false && blocked == false && requestedCampId != null`) + schimbare roluri (`admin`, `camp_manager`, `instructor`) + dezactivare globală.

---

## 2. Spreadsheet Web Admin 1-to-1 cu Excel-ul Recepției
- [ ] **Redesign Spreadsheet fidel Excel-ului actual (`04-Points-Chart-*.xlsx`)**
  - Layout familiar recepției, cu celule editabile direct pe zile, totaluri automate și evidențiere vizuală pentru elevii marcați `addedByInstructor: true`.
  - **Iconițe de Info (`ℹ️`)** lângă fiecare formulă/total care explică clar exact ce calcul s-a făcut (inclusiv corecția bug-ului `$J$86` vs `$J$85` din Copii 1).
  - **Tarifare pe 4 paliere** (`fixed_adult`, `fixed_child`, `real_adult`, `real_child`) + preț fix per punct Adulți/Copii configurabil exclusiv în Web Admin per tabără (`camps/{campId}.pricing`, ascuns din aplicația mobilă), în timp ce punctele instalațiilor Poiana Brașov se citesc global din `lift-points/{liftId}`.
  - **Expirare cod invitație (override opțional)** — în aplicația mobilă se calculează automat (`endDate + 1 zi`), fără câmp manual; eventuale prelungiri manuale se gestionează doar din Web Admin.
- [ ] **Import `.xlsx` inițial + Export `.xlsx` fidel**
  - Import tabără din Excel-ul gol generat înainte de tabără (cu suport opțional pentru coloanele `Telefon` / `Email` pe viitor).
  - Export `.xlsx` identic ca structură și formule pentru arhiva contabilă.
- [ ] **Decont Recepție, Cartele Fizice & Casierie**
  - Control puncte cartele `A` & `C` (început / încărcate / consumate / calculate / reale / diferență), balanță bani, numărător bancnote RON, donații la check-out, cheltuieli transport / parcări.
  - Suport complet pentru **Ski de Tură** (`direct_ron` + `paidDirectlyByParticipant`).
  - Blocare (`locked`) / Arhivare (`archived`) tabără și vizualizare `auditLogs`.

---

## 3. Portal Participanți (Web Mobile-First, Izolat pe Participant)
- [ ] **Autentificare simplă fără parolă (Email OTP via Cloud Function + Resend/Brevo)**
  - Un participant își vede **strict** propriile date (zero acces direct la Firestore — doar prin Cloud Functions cu token de sesiune scoped pe `participantId`).
- [ ] **Dashboard Participant**
  - Total puncte folosite pe zile, detalii urcări, avans achitat, cost total (cu tooltip `ℹ️` explicativ!), sold de plată / de primit.
- [ ] **Trasee GPX & Export Strava**
  - Vizualizare pe hartă a traseelor GPX înregistrate de instructorul grupei în zilele în care participantul a schiat cu acea grupă (sau a avut urcări bifate de acel instructor).
  - Descărcare `.gpx` și opțiune de upload direct în **Strava** (OAuth2 via Cloud Function, cu chei din variabile de mediu).

---

## 4. Infrastructură & Migrare Viitoare (NAS / Docker)
- [ ] Menținerea strictă a **Repository Pattern** atât în `apps/mobile`, cât și în `apps/web`, pentru migrare ușoară ulterioară de pe Firebase pe server personal NAS + Docker fără rescriere de UI.
