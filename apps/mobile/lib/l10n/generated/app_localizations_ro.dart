// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Romanian Moldavian Moldovan (`ro`).
class AppLocalizationsRo extends AppLocalizations {
  AppLocalizationsRo([String locale = 'ro']) : super(locale);

  @override
  String get appTitle => 'PdF Points';

  @override
  String get subtitleLogin =>
      'Aplicația offline-first a instructorilor pentru tabere ski & snowboard';

  @override
  String get instructorsOnlyNotice =>
      'Exclusiv pentru instructorii PdF — participanții își verifică punctele în Portalul Participanților.';

  @override
  String get email => 'Email';

  @override
  String get emailOrPhone => 'Email sau Telefon';

  @override
  String get emailOrPhoneHint => 'nume@exemplu.ro sau 07xx xxx xxx';

  @override
  String get emailHint => 'nume@exemplu.ro';

  @override
  String get password => 'Parolă';

  @override
  String get firstName => 'Prenume';

  @override
  String get lastName => 'Nume';

  @override
  String get phoneRequired => 'Telefon (obligatoriu)';

  @override
  String get phoneOptional => 'Telefon (opțional)';

  @override
  String get phoneHint => '0722 123 456 / +44...';

  @override
  String get signIn => 'Autentificare';

  @override
  String get continueWithGoogle => 'Continuă cu Google';

  @override
  String get orDivider => 'sau';

  @override
  String get register => 'Creează cont instructor';

  @override
  String get switchToRegister => 'Nu ai cont? Înregistrează-te';

  @override
  String get switchToLogin => 'Ai deja cont? Autentifică-te';

  @override
  String get signOut => 'Deconectare';

  @override
  String get enterDemoMode => 'Intră în Mod Demo (Offline, fără cont)';

  @override
  String get demoBanner => 'Mod Demo Offline';

  @override
  String get authDeletedBanner =>
      'Cererea anterioară de verificare a fost eliminată. Te poți autentifica din nou sau poți contacta responsabilul taberei.';

  @override
  String get authBiometricTitle => 'Deblocare rapidă';

  @override
  String authWelcomeBack(String name) {
    return 'Bine ai revenit, $name!';
  }

  @override
  String authBiometricSubtitle(String name) {
    return 'Folosește Amprenta / Face ID pentru a continua ca $name';
  }

  @override
  String get authBiometricReason =>
      'Confirmă identitatea pentru a debloca PdF Points';

  @override
  String get authBiometricButton => 'Deblochează cu Amprentă / Face ID';

  @override
  String get authBiometricSwitchAccount =>
      'Schimbă contul / Deconectare completă';

  @override
  String get authErrBiometricFailed =>
      'Verificarea biometrică a fost anulată sau nu a reușit. Încearcă din nou.';

  @override
  String get authErrFirebaseUnavailable =>
      'Firebase nu este disponibil momentan. Verifică conexiunea și reîncearcă.';

  @override
  String get authErrPhoneNotFound =>
      'Nu am găsit niciun cont asociat acestui număr de telefon. Verifică numărul sau autentifică-te cu emailul.';

  @override
  String get authErrPhoneInUse =>
      'Acest număr de telefon este deja asociat unui alt cont.';

  @override
  String get authErrGoogleOnly =>
      'Acest cont a fost creat cu Google (fără parolă). Apasă „Continuă cu Google” mai jos.';

  @override
  String get authErrUnauthorizedDomain =>
      'Domeniul curent nu este autorizat în Firebase Auth. Adaugă „abi2737.github.io” în Firebase Console → Authentication → Settings → Authorized domains.';

  @override
  String get authErrGoogleNotEnabled =>
      'Google Sign-In nu este activat încă în Firebase Console (Authentication → Sign-in method → Google).';

  @override
  String get authErrEmailInUse =>
      'Există deja un cont cu această adresă de email. Autentifică-te cu parola lui sau folosește alt email.';

  @override
  String get authErrInvalidEmail => 'Adresa de email nu este validă.';

  @override
  String get authErrWeakPassword =>
      'Parola este prea slabă. Folosește minim 6 caractere.';

  @override
  String get authErrTooManyRequests =>
      'Prea multe încercări consecutive. Așteaptă puțin și încearcă din nou.';

  @override
  String get authErrNetwork =>
      'Nu există conexiune la internet. Verifică rețeaua și încearcă din nou.';

  @override
  String get authErrPermissionDenied =>
      'Acces respins de regulile Firestore (permission-denied). Verifică dacă ai publicat ultimele reguli în Firebase Console.';

  @override
  String get authErrInvalidCredentials => 'Email/telefon sau parolă incorectă.';

  @override
  String get valEnterFirstName => 'Introdu prenumele';

  @override
  String get valEnterLastName => 'Introdu numele';

  @override
  String get valMin2Letters => 'Minim 2 litere';

  @override
  String get valLettersOnly => 'Doar litere, fără cifre';

  @override
  String get valPhoneRequired => 'Numărul de telefon este obligatoriu';

  @override
  String get valPhoneInvalid => 'Format invalid (ex. 0722 123 456)';

  @override
  String get valPhoneInvalidRo40 => 'Format +40 invalid (9 cifre după +40)';

  @override
  String get valPhoneInvalidRo10 =>
      '10 cifre pt. RO (07xx...) sau +prefix pt. străinătate (ex. +44...)';

  @override
  String get valPhoneTooShort => 'Prea scurt (minim 8 cifre)';

  @override
  String get valPhoneTooLong => 'Prea lung (maxim 15 cifre)';

  @override
  String get valEmailRequired => 'Introdu adresa de email';

  @override
  String get valEmailInvalid => 'Email invalid (ex. nume@domeniu.ro)';

  @override
  String get valLoginIdRequired => 'Introdu emailul sau numărul de telefon';

  @override
  String get valPasswordRequired => 'Introdu parola';

  @override
  String get valPasswordMin6 => 'Minim 6 caractere';

  @override
  String get pendingVerificationSubtitle => 'Verificare cont instructor';

  @override
  String get pendingBadgeWaiting => 'ÎN AȘTEPTARE APROBARE';

  @override
  String get pendingBadgeUnverified => 'CONT NEVERIFICAT';

  @override
  String get pendingStepAccount => 'Cont';

  @override
  String get pendingStepCampCode => 'Cod tabără';

  @override
  String get pendingStepApproval => 'Aprobare';

  @override
  String pendingGreeting(String name) {
    return 'Salut, $name!';
  }

  @override
  String get pendingGreetingFallback => 'Salut!';

  @override
  String get pendingHeroWaitingSubtitle =>
      'Cererea ta este activă. De îndată ce responsabilul taberei o aprobă, aplicația se deschide automat.';

  @override
  String get pendingHeroCodeSubtitle =>
      'Pentru protecția datelor din tabere, introdu codul taberei ca responsabilul să îți poată confirma contul.';

  @override
  String get pendingStep2Title => 'Pasul 2 · Codul taberei';

  @override
  String get pendingChangeCodeTitle => 'Schimbă codul taberei';

  @override
  String get pendingStep2Subtitle =>
      'Primești codul pe grupul de WhatsApp al taberei.';

  @override
  String get pendingCampCodeLabel => 'Cod tabără (ex. pdf2027)';

  @override
  String get pendingSubmitRequest => 'Trimite cererea de verificare';

  @override
  String get pendingBackToWaiting => 'Înapoi la statusul de așteptare';

  @override
  String get pendingWaitingTitle => 'Cerere trimisă cu succes';

  @override
  String get pendingWaitingSubtitle => 'Așteaptă confirmarea responsabilului';

  @override
  String get pendingRequestedCampLabel => 'Tabără solicitată';

  @override
  String get pendingAutoUnlockNote =>
      'Nu este nevoie să dai refresh — când responsabilul taberei sau administratorul îți aprobă contul, vei intra automat în tabără.';

  @override
  String pendingWaitingBody(String campName) {
    return 'Cererea ta pentru $campName este vizibilă pentru responsabilul taberei și administratori. Poți lăsa pagina deschisă sau reveni mai târziu — accesul se activează automat.';
  }

  @override
  String get pendingChangeCampCode => 'Schimbă codul taberei';

  @override
  String get pendingDetailsTitle => 'Datele tale (obligatorii pt aprobare)';

  @override
  String get pendingDetailsSubtitle =>
      'Responsabilul taberei vede numele și telefonul când aprobă cererea.';

  @override
  String get pendingSaveDetails => 'Salvează datele';

  @override
  String get pendingSavedShort => 'Salvat ✓';

  @override
  String get pendingDetailsSaved => 'Datele de profil au fost salvate ✓';

  @override
  String pendingRequestSent(String campName) {
    return 'Cererea a fost trimisă pentru $campName ✓';
  }

  @override
  String pendingRejectedTitle(String campName) {
    return 'Cerere respinsă pentru $campName';
  }

  @override
  String get pendingRejectedBody =>
      'Datele tale personale au rămas salvate mai jos. Poți introduce un alt cod de tabără sau poți contacta organizatorul.';

  @override
  String get pendingBlockedTitle => 'Acces restricționat';

  @override
  String get pendingBlockedHeadline => 'Aplicație exclusiv pentru instructori';

  @override
  String get pendingBlockedBody =>
      'Acest cont a fost blocat de un administrator deoarece aplicația PdF Points este rezervată exclusiv instructorilor PdF. Dacă ești participant, folosește Portalul Participanților. Dacă crezi că este o eroare, contactează administratorul taberei.';

  @override
  String get pendingErrIncompleteProfile =>
      'Completează mai întâi Prenumele, Numele și Telefonul în secțiunea de mai jos.';

  @override
  String get pendingErrEmptyCode =>
      'Introdu codul de tabără primit de la responsabil.';

  @override
  String get pendingErrExpiredCode =>
      'Acest cod de tabără a expirat. Cere un cod activ de la responsabilul taberei.';

  @override
  String get pendingErrPhoneInUse =>
      'Acest număr de telefon este deja folosit de un alt cont.';

  @override
  String get pendingErrInvalidCode =>
      'Cod de tabără invalid. Verifică literele și cifrele primite pe WhatsApp.';

  @override
  String get pendingErrAccountBlocked =>
      'Acest cont a fost blocat de un administrator.';

  @override
  String get pendingErrSubmitFailed =>
      'Nu am putut trimite cererea. Verifică codul sau conexiunea la internet.';

  @override
  String get pendingErrSaveProfileFailed =>
      'Nu am putut salva datele. Încearcă din nou.';

  @override
  String openCampNamed(String name) {
    return 'Deschide: $name';
  }

  @override
  String get browseCamps => 'Vezi toate taberele';

  @override
  String pendingRequestsTitle(int count) {
    return 'Cereri de activare · $count';
  }

  @override
  String get pendingRequestsSubtitle =>
      'Instructori care au introdus codul taberei și așteaptă confirmarea ta.';

  @override
  String get pendingBadge => 'ÎN AȘTEPTARE';

  @override
  String get pendingApproveEnroll => 'Aprobă & Înrolează';

  @override
  String get pendingRejectBtn => 'Respinge';

  @override
  String get pendingBlockBtn => 'Blochează';

  @override
  String pendingApprovedSnack(String name) {
    return '$name a fost aprobat și înrolat în tabără ✓';
  }

  @override
  String pendingRejectedSnack(String name) {
    return 'Cererea pentru $name a fost respinsă.';
  }

  @override
  String pendingBlockedSnack(String name) {
    return 'Contul $name a fost blocat.';
  }

  @override
  String get rejectPendingDialogTitle => 'Respingi cererea de activare?';

  @override
  String rejectPendingDialogBody(String name, String email, String campName) {
    return 'Cererea lui $name ($email) pentru $campName va fi respinsă. Contul și datele personale (nume, telefon) rămân salvate, astfel încât să poată introduce un alt cod de tabără dacă a greșit.';
  }

  @override
  String get rejectPendingConfirm => 'Respinge cererea';

  @override
  String get blockPendingDialogTitle => 'Blochezi definitiv acest cont?';

  @override
  String blockPendingDialogBody(String name, String email) {
    return 'Sigur vrei să blochezi contul $name ($email)? Nu va mai putea trimite cereri de tabără (recomandat dacă un participant și-a făcut cont din greșeală). Adminul îl va putea debloca sau șterge definitiv din Web Admin.';
  }

  @override
  String get blockPendingConfirm => 'Blochează contul';

  @override
  String get timeJustNow => 'chiar acum';

  @override
  String timeMinutesAgo(int minutes) {
    return 'acum $minutes min';
  }

  @override
  String timeHoursAgo(int hours) {
    return 'acum $hours h';
  }

  @override
  String timeDaysAgo(int days) {
    return 'acum $days zile';
  }

  @override
  String get selectCamp => 'Alege Tabăra';

  @override
  String get allCamps => 'Toate taberele';

  @override
  String get myCamps => 'Taberele mele';

  @override
  String get joinWithCode => 'Intră cu cod tabără';

  @override
  String get campCodeHint => 'Cod tabără (ex. pdfiarna)';

  @override
  String get join => 'Intră';

  @override
  String get invalidCampCode => 'Cod de tabără invalid.';

  @override
  String get noCampsYet => 'Nu ești înscris încă în nicio tabără.';

  @override
  String get tabGroup => 'Grupa Mea';

  @override
  String get tabCamps => 'Tabere';

  @override
  String get tabMap => 'Hartă';

  @override
  String get tabMapGpx => 'Hartă & GPX';

  @override
  String get tabGpx => 'Trasee GPX';

  @override
  String get tabSettings => 'Setări';

  @override
  String get noActiveCampTitle => 'Nicio tabără activă selectată';

  @override
  String get noActiveCampSubtitle =>
      'Deschide o tabără din tab-ul Tabere pentru a începe să adaugi puncte pentru grupa ta.';

  @override
  String get openCampsTab => 'Deschide Tabere';

  @override
  String get online => 'Online · Sincronizat';

  @override
  String get offline => 'Offline · Salvat local';

  @override
  String get campLocked =>
      'Tabăra este blocată de admin — editarea nu mai este permisă.';

  @override
  String get myCards => 'Cartelele mele (sold estimat)';

  @override
  String get lowBalance => 'Sold mic';

  @override
  String get addLift => 'Adaugă urcare';

  @override
  String get whatsappReport => 'Raport WhatsApp';

  @override
  String get addStudentToGroup => 'Adaugă elev în grupă';

  @override
  String get searchParticipant => 'Caută participant...';

  @override
  String get selectLift => 'Alege instalația';

  @override
  String get selectParticipants => 'Alege participanții';

  @override
  String get next => 'Continuă';

  @override
  String get back => 'Înapoi';

  @override
  String get liftCatCableCar => 'Telecabină';

  @override
  String get liftCatGondola => 'Gondolă';

  @override
  String get liftCatChairlift => 'Telescaun';

  @override
  String get liftCatSkilift => 'Teleschi';

  @override
  String get addGuestTitle => '+ Participant din altă grupă (one-off)';

  @override
  String get cardOverride => 'Cartelă folosită (override opțional)';

  @override
  String get cardAuto => 'Automat (cartela mea A / C)';

  @override
  String get pointsPoiana => 'Puncte Poiana';

  @override
  String get otherResortRon => 'Altă zonă (RON)';

  @override
  String get locationLabel => 'Locație (ex. Sinaia, Bâlea)';

  @override
  String get liftNameLabel => 'Mijloc urcare (ex. Telecabină)';

  @override
  String get costRonLabel => 'Cost (RON)';

  @override
  String get paidDirectlyLabel =>
      'Plătit direct de participant (0 RON la decont)';

  @override
  String get saveLift => 'Salvează urcarea';

  @override
  String get duplicateWarningTitle => 'Posibilă dublură (< 3 min) pentru:';

  @override
  String get saveAnyway => 'Salvează oricum';

  @override
  String get cancel => 'Anulează';

  @override
  String get clear => 'Șterge';

  @override
  String get delete => 'Șterge';

  @override
  String get copy => 'Copiază';

  @override
  String get share => 'Trimite / Share';

  @override
  String get copied => 'Copiat în clipboard ✓';

  @override
  String get noLiftsForDay => 'Nicio urcare înregistrată în această zi.';

  @override
  String get guestBadge => 'Altă grupă';

  @override
  String get paidDirectBadge => 'Plătit direct';

  @override
  String get ptsUnit => 'pct';

  @override
  String get instructorRole => 'Instructor (Cartelă Adult A)';

  @override
  String get moveFromGroupTitle => 'Participant în altă grupă';

  @override
  String moveFromGroupBody(String name, String oldGroup) {
    return '$name este deja în grupa $oldGroup. Vrei să îl muți în grupa ta? Fostul instructor va primi o notificare în aplicație.';
  }

  @override
  String get move => 'Mută';

  @override
  String get removeFromGroup => 'Scoate din grupa mea';

  @override
  String get removeFromGroupTitle => 'Scoate elevul din grupă?';

  @override
  String removeFromGroupBody(String name, String groupName) {
    return 'Sigur vrei să îl scoți pe $name din grupa $groupName? Punctele deja înregistrate rămân salvate, iar elevul devine „Nealocat” și poate fi preluat de alt instructor.';
  }

  @override
  String get acknowledgeNotice => 'Am înțeles';

  @override
  String transferNoticeText(
    String studentName,
    String toGroup,
    String movedBy,
  ) {
    return '$studentName a fost mutat(ă) în grupa $toGroup (de $movedBy).';
  }

  @override
  String get createMyGroup => 'Creează grupa mea';

  @override
  String get groupNameLabel => 'Nume grupă (ex. Alex Începători)';

  @override
  String get groupPhotoLabel => 'Poză cu grupa (opțional)';

  @override
  String get changeGroupPhoto => 'Poză grupă';

  @override
  String get changeProfilePhoto => 'Schimbă poza de profil';

  @override
  String get addMissingStudent => 'Adaugă elev nou (lipsește din listă)';

  @override
  String get addMissingStudentCompact => 'Adaugă elev nou';

  @override
  String get addedByInstructorBadge => 'Adăugat de instructor';

  @override
  String addedByNamedBadge(String name) {
    return 'Adăugat de $name';
  }

  @override
  String get editStudentDetails => 'Editează telefon / notițe';

  @override
  String get commentLabel => 'Notițe / nivel (opțional)';

  @override
  String get save => 'Salvează';

  @override
  String get sendAlert => 'Trimite Alertă 1-Tap';

  @override
  String get alertLost => 'Participant rătăcit';

  @override
  String get alertLowPoints => 'Fără puncte pe cartelă';

  @override
  String get alertMeetup => 'Întâlnire la locația mea';

  @override
  String get alertEmergency => 'Urgență / Accidentare';

  @override
  String get alertSent => 'Alertă trimisă tuturor instructorilor ✓';

  @override
  String get activeAlerts => 'Alerte Active';

  @override
  String get resolve => 'Rezolvă';

  @override
  String get language => 'Limbă / Language';

  @override
  String get darkMode => 'Mod Întunecat';

  @override
  String get settingsPreferencesHeader => 'PREFERINȚE';

  @override
  String get settingsAccountHeader => 'CONT';

  @override
  String get darkModeSub =>
      'Modul luminos cu contrast ridicat este recomandat pe zăpadă';

  @override
  String get switchCamp => 'Schimbă Tabăra';

  @override
  String get changeCamp => 'Schimbă Tabăra';

  @override
  String get resetDemoData => 'Resetează Datele Demo';

  @override
  String get campStartDate => 'Data de început';

  @override
  String get campEndDate => 'Data de final';

  @override
  String campSkiDaysSummary(int count, String first, String last) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zile de schi ($first → $last)',
      one: '1 zi de schi ($first)',
    );
    return '$_temp0';
  }

  @override
  String get weekdayMon => 'Lun';

  @override
  String get weekdayTue => 'Mar';

  @override
  String get weekdayWed => 'Mie';

  @override
  String get weekdayThu => 'Joi';

  @override
  String get weekdayFri => 'Vin';

  @override
  String get weekdaySat => 'Sâm';

  @override
  String get weekdaySun => 'Dum';

  @override
  String get reportDayTotal => 'total zi';

  @override
  String get reportGuestsHeader =>
      'Alți participanți / mutați (pe cartela mea):';

  @override
  String get reportPaidDirectly => 'plătit direct';

  @override
  String get gpxActivityAlpineSki => 'Schi alpin (Strava)';

  @override
  String get gpxActivitySnowboard => 'Snowboard (Strava)';

  @override
  String get gpxActivityBackcountrySki => 'Schi de tură (Strava)';

  @override
  String get gpxActivityWalk => 'Plimbare / Test';

  @override
  String get gpxActivityRun => 'Alergare / Test';

  @override
  String get gpxActivityRide => 'Bicicletă / Test';

  @override
  String gpxTrimReasonStationaryEnd(int minutes) {
    return 'Am sugerat tăierea a ~$minutes min de staționare la final.';
  }

  @override
  String gpxTrimReasonStationaryStart(int minutes) {
    return 'Am sugerat tăierea a ~$minutes min de staționare la început.';
  }

  @override
  String gpxTrimReasonStationaryBoth(int startMinutes, int endMinutes) {
    return 'Am sugerat tăierea staționării (~$startMinutes min la start, ~$endMinutes min la final).';
  }

  @override
  String gpxTrimReasonLeftPoiana(int minutes) {
    return 'Traseul a ieșit din Poiana Brașov — am sugerat tăierea drumului după stațiune (~$minutes min).';
  }

  @override
  String gpxTrimReasonStartAndLeftPoiana(int startMinutes) {
    return 'Am sugerat tăierea staționării de la start (~$startMinutes min) și segmentul după ieșirea din Poiana Brașov.';
  }

  @override
  String get alertWaTitleLost => '⚠️ PARTICIPANT RĂTĂCIT';

  @override
  String get alertWaTitleEmergency => '🚨 URGENȚĂ / ACCIDENTARE';

  @override
  String get alertWaTitleLowPoints => '💳 FĂRĂ PUNCTE PE CARTELĂ';

  @override
  String get alertWaTitleMeetup => '📍 ÎNTÂLNIRE PE PÂRTIE';

  @override
  String get alertWaInstructorLabel => 'Instructor';

  @override
  String get alertWaParticipantLabel => 'Participant';

  @override
  String get alertWaGroupWord => 'Grupa';

  @override
  String get alertWaDetailsLabel => 'Detalii';

  @override
  String get alertWaLocationLabel => 'Locație';

  @override
  String get deleteLiftTooltip => 'Șterge urcarea';

  @override
  String get confirmDeleteLiftTitle => 'Confirmă ștergerea urcării';

  @override
  String confirmDeleteLiftBody(
    String liftName,
    String valueLabel,
    String personName,
  ) {
    return 'Sigur vrei să ștergi urcarea „$liftName” ($valueLabel) pentru $personName?';
  }

  @override
  String get removeBtn => 'Scoate';

  @override
  String studentRemovedFromGroupSnack(String name) {
    return '$name a fost scos din grupă (Nealocat).';
  }

  @override
  String editLiftPointsTitle(String liftName) {
    return 'Modifică punctele · $liftName';
  }

  @override
  String get editLiftPointsHelp =>
      'Util când tariful în puncte se schimbă în timpul sezonului sau în funcție de zi/condiții.';

  @override
  String get editLiftPointsGlobalToggle =>
      'Actualizează global pentru toate taberele din Poiana Brașov și confirmă pt azi';

  @override
  String confirmPointsBtn(int points, String unit) {
    return 'Confirmă $points $unit';
  }

  @override
  String get step1Of2Label => 'Pasul 1 din 2';

  @override
  String get enterLiftAndCostError =>
      'Completează mijlocul de urcare și costul în RON.';

  @override
  String get liftUnverifiedTodayHint => 'Neverificat azi · apasă pe puncte';

  @override
  String get myGroupLabel => 'Grupa mea';

  @override
  String get clearAll => 'Debifează toți';

  @override
  String get selectAll => 'Selectează toți';

  @override
  String get guestStudentTitle => 'Altă grupă';

  @override
  String guestSelectedCount(int count) {
    return '$count selectați (one-off)';
  }

  @override
  String get done => 'Gata';

  @override
  String get noOtherGroupParticipants =>
      'Nu s-a găsit niciun participant din altă grupă.';

  @override
  String get groupLabel => 'Grupa';

  @override
  String get unassigned => 'Nealocat';

  @override
  String get groupPhotoUpdatedSnack => 'Poza grupei a fost actualizată ✓';

  @override
  String get studentParentPhoneLabel => 'Telefon participant / părinte';

  @override
  String get skipPhoneCheckboxLabel => 'Nu are telefon / completez mai târziu';

  @override
  String get noStudentMatchHint =>
      'Niciun rezultat în lista existentă. Folosește butonul de mai sus pentru a adăuga un elev nou.';

  @override
  String get currentGroupLabel => 'Grupa actuală';

  @override
  String get noPhone => 'Fără telefon';

  @override
  String get phoneWord => 'Telefon';

  @override
  String get missingPhonePromptBody =>
      'Numărul de telefon lipsește. Introdu-l acum pentru urgențe pe pârtie sau bifează mai jos.';

  @override
  String get addToGroupBtn => 'Adaugă în grupă';

  @override
  String get addBtn => 'Adaugă';

  @override
  String get newCampStudentTitle => 'Elev nou în tabără';

  @override
  String addedByInstructorNotice(String badge) {
    return 'Elevul va fi marcat cu „$badge” ca recepția să îl vadă imediat în decont.';
  }

  @override
  String get todayTotalLabel => 'Total azi';

  @override
  String liftSavedForCountSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Urcare salvată pentru $count persoane',
      one: 'Urcare salvată pentru 1 persoană',
    );
    return '$_temp0';
  }

  @override
  String get undoBtn => 'Anulează';

  @override
  String get liftUndoneSnack => 'Urcarea a fost anulată.';

  @override
  String get addLiftFabLabel => 'Urcare';

  @override
  String get reportBtnShort => 'Raport';

  @override
  String studentsInGroupCount(int count) {
    return '$count elevi în grupă';
  }

  @override
  String get noGroupYetTitle => 'Nu ai încă o grupă creată în această tabără.';

  @override
  String groupStudentsHeader(int count) {
    return 'Elevii grupei ($count)';
  }

  @override
  String get addStudentShortBtn => 'Elev';

  @override
  String get noStudentsInGroupHint =>
      'Nu ai încă elevi în grupă. Apasă „Elev” pentru a adăuga.';

  @override
  String guestsTransferredTodayHeader(int count) {
    return 'Alți participanți / mutați azi ($count)';
  }

  @override
  String get campCodeExpiredShort => 'Acest cod de tabără a expirat.';

  @override
  String get campStatusBadgeLocked => 'BLOCATĂ';

  @override
  String get campStatusBadgeArchived => 'ARHIVATĂ';

  @override
  String get campStatusBadgeLive => 'LIVE';

  @override
  String get campStatusBadgeUpcoming => 'VIITOARE';

  @override
  String get campStatusBadgePast => 'TRECUTĂ';

  @override
  String get fabFromExcel => 'Din Excel (.xlsx)';

  @override
  String get fabCreateManual => 'Creează manual';

  @override
  String get emptyCampsAdminHint =>
      'Apasă butonul + din dreapta jos pentru a importa taberele din Excel (.xlsx) sau a crea una manual.';

  @override
  String campsShownCount(int count) {
    return '$count tabere afișate';
  }

  @override
  String pastCampsChip(String prefix, int count) {
    return '${prefix}Trecute ($count)';
  }

  @override
  String pendingInstructorsBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instructori așteaptă aprobare',
      one: '1 instructor așteaptă aprobare',
    );
    return '$_temp0';
  }

  @override
  String get noActiveOrUpcomingCamps =>
      'Nu ai tabere active sau viitoare momentan.';

  @override
  String showPastCampsBtn(int count) {
    return 'Arată taberele trecute ($count)';
  }

  @override
  String get roleManagerBadge => 'RESPONSABIL';

  @override
  String get roleAdminBadge => 'ADMIN';

  @override
  String get roleInstructorBadge => 'INSTRUCTOR';

  @override
  String campPendingCountBadge(int count) {
    return '$count în așteptare';
  }

  @override
  String codeCopiedSnack(String code) {
    return 'Cod copiat: $code';
  }

  @override
  String get campActiveCheckBadge => 'Activă ✓';

  @override
  String get campTypeAdultSki => 'Schi Adulți';

  @override
  String get campTypeSnowboard => 'Snowboard';

  @override
  String get campTypeAdultMixed => 'Schi & Snowboard';

  @override
  String get campTypeAdolescents => 'Adolescenți';

  @override
  String get campTypeKids => 'Tabără Copii (A + C)';

  @override
  String get campTypeSkiTouring => 'Ski de Tură (Multi-locație)';

  @override
  String get campTypeSkiTouringShort => 'Ski de Tură';

  @override
  String get importExcelTitle => 'Importă tabere din Excel (.xlsx)';

  @override
  String get importExcelDescription =>
      'Fișierele sunt procesate local și salvate direct în Firestore, cu tine pus automat ca responsabil de tabără și cod de invitație cu expirare.';

  @override
  String get importExcelShift2027 => 'Mută automat datele pe 2027';

  @override
  String get importExcelEmptyCamp =>
      'Tabără goală (participanți, avansuri, cartele — fără punctele vechi)';

  @override
  String get importExcelChooseFiles =>
      'Alege fișiere .xlsx (poți selecta mai multe)';

  @override
  String importExcelChangeFiles(int count) {
    return 'Schimbă fișierele ($count selectate)';
  }

  @override
  String importExcelSummaryCounts(int students, int cards, int lifts) {
    return '$students elevi · $cards cartele · $lifts urcări';
  }

  @override
  String importExcelCodeExpires(String code, String date) {
    return 'Cod: $code (expiră $date)';
  }

  @override
  String importExcelSuccessSnack(int count) {
    return 'Am importat $count tabere în Firestore ✓';
  }

  @override
  String importCountBtn(int count) {
    return 'Importă ($count)';
  }

  @override
  String get createNewCampTitle => 'Creează tabără nouă';

  @override
  String campCreatedSnack(String code) {
    return 'Tabără creată ✓ Cod: $code';
  }

  @override
  String get createCampBtn => 'Creează tabăra';

  @override
  String get campNameHintLabel => 'Nume tabără (ex. Ski de Tură - 2027)';

  @override
  String get campTypeLabel => 'Tip tabără';

  @override
  String get instructorInviteCodeLabel => 'Cod invitație instructori';

  @override
  String get campManagersSheetTitle => 'Responsabili de tabără';

  @override
  String get campManagersSheetSubtitle =>
      'Orice coleg activ selectat aici primește drepturi de administrare strict pe această tabără.';

  @override
  String get enrolledInstructorsSheetTitle => 'Instructori înrolați în tabără';

  @override
  String get editCampTitle => 'Editează tabăra';

  @override
  String get campUpdatedSnack => 'Tabăra a fost actualizată ✓';

  @override
  String get campNameLabel => 'Nume tabără';

  @override
  String get campStatusLabel => 'Status tabără';

  @override
  String get campStatusOptionActive => 'Activă';

  @override
  String get campStatusOptionLocked => 'Blocată (doar citire)';

  @override
  String get campStatusOptionArchived => 'Arhivată (trecută)';

  @override
  String get deleteCampDialogTitle => 'Ștergi definitiv tabăra?';

  @override
  String deleteCampDialogBody(String campName) {
    return 'Sigur vrei să ștergi „$campName” cu toți participanții, grupele și urcările ei? Acțiunea nu poate fi anulată.';
  }

  @override
  String get deleteCampBtn => 'Șterge tabăra';

  @override
  String get campNotFound => 'Tabăra nu a fost găsită.';

  @override
  String get editCampTooltip => 'Editează tabăra';

  @override
  String get bentoStudentsLabel => 'Elevi';

  @override
  String get bentoGroupsLabel => 'Grupe';

  @override
  String get bentoCardsLabel => 'Cartele';

  @override
  String get activeCampGoToGroupBtn => 'Tabără activă ✓ · Mergi la Grupa Mea';

  @override
  String get openInMyGroupBtn => 'Deschide în Grupa Mea';

  @override
  String campPendingInstructorsTitle(int count) {
    return 'Instructori în așteptare ($count)';
  }

  @override
  String get campPendingInstructorsSubtitle =>
      'Au introdus codul acestei tabere și așteaptă aprobarea ta.';

  @override
  String get infoAndScheduleTitle => 'Informații & Program';

  @override
  String get inviteCodeLabel => 'Cod invitație';

  @override
  String groupsSectionHeader(int count) {
    return 'Grupe ($count)';
  }

  @override
  String get noGroupsCreatedYet =>
      'Nu există grupe create încă în această tabără.';

  @override
  String get studentsCountWord => 'elevi';

  @override
  String get noStudentsAssignedYet => 'Niciun elev alocat încă.';

  @override
  String unassignedParticipantsHeader(int count) {
    return 'Participanți nealocați ($count)';
  }

  @override
  String instructorsSectionHeader(int count) {
    return 'Instructori ($count)';
  }

  @override
  String managersCountBtn(int count) {
    return 'Responsabili ($count)';
  }

  @override
  String enrolledCountBtn(int count) {
    return 'Înrolați ($count)';
  }

  @override
  String instructorsEnrolledSummary(int count) {
    return '$count instructori înrolați în aplicație.';
  }

  @override
  String get appEnrolledLabel => 'Înrolat în app';

  @override
  String get editProfileTitle => 'Editează datele de profil';

  @override
  String get editProfilePhoneNote =>
      'Numărul de telefon poate fi folosit și pentru autentificarea în aplicație.';

  @override
  String get profileUpdatedSnack => 'Datele de profil au fost actualizate ✓';

  @override
  String get biometricEnableReason =>
      'Confirmă amprenta sau Face ID pentru a activa autentificarea rapidă';

  @override
  String get biometricEnabledSnack =>
      'Autentificarea cu Amprentă / Face ID a fost activată ✓';

  @override
  String get biometricEnableFailedSnack =>
      'Activarea a fost anulată sau senzorul biometric nu a răspuns.';

  @override
  String get biometricDisabledSnack =>
      'Autentificarea cu Amprentă / Face ID a fost dezactivată.';

  @override
  String manageUsersSheetTitle(int count) {
    return 'Instructori & Aprobări conturi ($count)';
  }

  @override
  String get manageUsersManagerSubtitle =>
      'Ca Responsabil de tabără poți aproba sau respinge cererile pentru taberele tale.';

  @override
  String get approveBtn => 'Aprobă';

  @override
  String get deactivateAccountTitle => 'Dezactivezi contul?';

  @override
  String deactivateAccountBody(String name) {
    return '$name nu va mai putea accesa taberele până la reactivare.';
  }

  @override
  String get deactivateBtn => 'Dezactivează';

  @override
  String get roleOptionInstructor => 'Rol: Instructor';

  @override
  String get roleOptionCampManager => 'Rol: Responsabil de tabără';

  @override
  String get roleOptionAdmin => 'Rol: Admin';

  @override
  String get deactivateAccountMenu => 'Dezactivează contul';

  @override
  String get profilePhotoUpdatedSnack => 'Poza de profil a fost actualizată ✓';

  @override
  String get editNameAndPhoneTooltip => 'Editează nume & telefon';

  @override
  String get biometricSettingTitle => 'Amprentă / Face ID';

  @override
  String get biometricSubActive =>
      'Activ · Deblocare rapidă la deschidere sau blocare manuală';

  @override
  String get biometricSubSupported =>
      'Deblochează aplicația rapid cu amprenta sau Face ID (inclusiv offline)';

  @override
  String get biometricSubUnsupported =>
      'Indisponibil pe acest dispozitiv sau browser';

  @override
  String get adminSectionTitle => 'Administrare Firebase (v2)';

  @override
  String get managerSectionTitle => 'Responsabil de tabără (v2)';

  @override
  String get importExcelTileTitle => 'Importă tabere din Excel (.xlsx)';

  @override
  String get importExcelTileSubtitle =>
      'Încarcă unul sau mai multe fișiere .xlsx pe 2027 direct în Firestore';

  @override
  String get adminUsersTileTitle => 'Instructori, Roluri & Aprobări';

  @override
  String get managerUsersTileTitle => 'Aprobări instructori noi';

  @override
  String get adminUsersTileSubtitle =>
      'Aprobă conturi, setează Responsabili de tabără sau dezactivează';

  @override
  String get managerUsersTileSubtitle => 'Aprobă conturile noi în așteptare';

  @override
  String get lockBiometricTileTitle => 'Blochează (Amprentă / Face ID)';

  @override
  String get lockBiometricTileSubtitle =>
      'Păstrează accesul rapid de pe ecranul de Login';

  @override
  String get fullSignOut => 'Deconectare completă';

  @override
  String get gpxRecoveredTrackTitle => 'Traseu GPX recuperat';

  @override
  String get gpxTrimSaveTitle => 'Trim & Salvare GPX (Strava)';

  @override
  String get discardGpxDialogTitle => 'Renunți la traseul GPX?';

  @override
  String get discardGpxDialogBody =>
      'Punctele GPS înregistrate în această sesiune vor fi șterse definitiv.';

  @override
  String get discardGpxConfirmBtn => 'Șterge traseul';

  @override
  String get gpxLegendKept => 'Păstrat';

  @override
  String get gpxLegendTrimmed => 'Tăiat';

  @override
  String get gpxApplySuggestionBtn => 'Aplică sugestia';

  @override
  String get gpxFullTrackBtn => 'Traseul complet';

  @override
  String get gpxTrackTitleLabel => 'Titlu traseu (Strava)';

  @override
  String get gpxActivityTypeLabel => 'Tip activitate Strava';

  @override
  String get gpxSaveAndShareBtn => 'Salvează & Share .gpx (Strava)';

  @override
  String get gpxDownloadBtn => 'Descarcă .gpx';

  @override
  String get gpxSaveOnlyBtn => 'Doar salvează';

  @override
  String get gpxDiscardBtn => 'Renunță și șterge traseul';

  @override
  String get gpxSpeedLabel => 'Viteză';

  @override
  String get timeNowShort => 'acum';

  @override
  String gpxDownloadedSnack(String fileName) {
    return 'Fișier descărcat: $fileName (încarcă-l direct în Strava).';
  }

  @override
  String gpxSavedSnack(String distanceKm, int dropM) {
    return 'GPX salvat: $distanceKm km · ${dropM}m↓';
  }

  @override
  String get gpsErrServiceDisabledTitle => 'GPS dezactivat';

  @override
  String get gpsErrServiceDisabledSub =>
      'Activează serviciul de localizare (GPS) al telefonului pentru a înregistra traseul.';

  @override
  String get gpsErrSignalUnavailableTitle => 'Semnal GPS indisponibil';

  @override
  String get gpsErrSignalUnavailableSub =>
      'Nu am primit încă o coordonată GPS. Încearcă afară sau lângă o fereastră și verifică dacă Location este pornit.';

  @override
  String get gpsErrPermissionDeniedTitle => 'Permisiune GPS necesară';

  @override
  String get gpsErrPermissionDeniedSub =>
      'Permite accesul la locație ca să putem înregistra traseul tău GPX real.';

  @override
  String get gpsErrPermissionBlockedTitle => 'Acces la locație blocat';

  @override
  String get gpsErrPermissionBlockedSub =>
      'Accesul la GPS a fost blocat anterior pentru această aplicație / pagină.';

  @override
  String get gpsPwaStepsIos =>
      '1. Deschide Settings → Privacy & Security → Location Services → Safari Websites → While Using.\n2. Revino în PdF Points și apasă „Reîncearcă GPS”.';

  @override
  String get gpsPwaStepsAndroid =>
      '1. Ține apăsat pe iconița PdF Points de pe ecran (sau apasă iconița de lângă bara de adresă în Chrome) → App info / Site settings → Permissions → Location → Allow.\n2. Revino aici și apasă „Reîncearcă GPS”.';

  @override
  String get gpsPwaHowToHeader =>
      'Cum activezi în PWA (browserul nu permite deschiderea automată a Setărilor):';

  @override
  String get openSettingsBtn => 'Deschide Setările';

  @override
  String get retryGpsBtn => 'Reîncearcă GPS';

  @override
  String get testDemoTrackBtn => 'Testează cu traseu Demo simulat';

  @override
  String get realGpsStartedSnack =>
      'GPS real pornit — traseul se salvează local la fiecare punct.';

  @override
  String get trackTooShortSnack =>
      'Traseu prea scurt (minim 2 puncte GPS). Mișcă-te câțiva metri și încearcă din nou.';

  @override
  String get lastLiftLabel => 'Ultima instalație';

  @override
  String get centerMapBtn => 'Centrează';

  @override
  String get callBtn => 'Sună';

  @override
  String get alertPinAddedSnack => 'Pin alertă adăugat pe hartă.';

  @override
  String get alertsCoordinationTitle => 'Alerte & Coordonare';

  @override
  String get showOnMapTooltip => 'Arată pe hartă';

  @override
  String get dropPinAndWhatsAppHeader =>
      'Trimite pin pe hartă + mesaj WhatsApp';

  @override
  String get alertLostSub =>
      'Alege elevul din grupă + trimite locația pe WhatsApp';

  @override
  String get alertEmergencySub =>
      'Alege participantul + coordonate GPS pentru ajutor rapid';

  @override
  String get alertMeetupSub =>
      'Pin de întâlnire pentru colegi (ex. prânz / regrupare)';

  @override
  String get alertLowPointsSub =>
      'Anunță colegii din apropiere că ai nevoie de puncte';

  @override
  String get searchBoostActiveTitle => 'Mod Caută activ (refresh 30s)';

  @override
  String get searchBoostEnableTitle => 'Activează Mod Caută (20 min · 30s)';

  @override
  String get searchBoostSubtitle =>
      'Actualizează pinul mai des; revine automat la 3 min.';

  @override
  String get stopBtn => 'Oprește';

  @override
  String get startBtn => 'Pornește';

  @override
  String get searchStudentGroupFirstHint =>
      'Caută elev (ai tăi sunt primii)...';

  @override
  String myGroupNamedHeader(String groupName) {
    return 'Grupa mea ($groupName)';
  }

  @override
  String get otherCampParticipantsHeader => 'Alți participanți din tabără';

  @override
  String get shortDetailsOptionalLabel => 'Detalii scurte (opțional)';

  @override
  String get pinOnlyBtn => 'Doar pin';

  @override
  String get pinAndWhatsAppBtn => 'Pin + WhatsApp';

  @override
  String get aStudentFallback => 'un participant';

  @override
  String alertDefaultLost(String who) {
    return 'Caut pe $who — mă poate ajuta cineva în zona pârtiei?';
  }

  @override
  String alertDefaultEmergency(String who) {
    return 'Urgență / accidentare ($who) — am nevoie de ajutor la locația din pin!';
  }

  @override
  String get alertDefaultMeetup => 'Ne vedem la locația din pin!';

  @override
  String get alertDefaultLowPoints =>
      'Am rămas fără puncte pe cartelă — cine e aproape de turnicheți?';

  @override
  String get noGpxTracksSavedYet =>
      'Niciun traseu GPX salvat încă. Apasă „Rec GPX” pe hartă pentru a înregistra tura.';

  @override
  String get showOnMapBtn => 'Vezi pe hartă';

  @override
  String mapStatusSolo(int count) {
    return 'Mod Solo · $count trasee GPX';
  }

  @override
  String get mapStatusSearchBoost => 'Mod Caută · 30s';

  @override
  String get mapStatusPinLive => 'Pin activ · 3 min';

  @override
  String mapStatusPoianaInstructors(int count) {
    return 'Poiana · $count instructori';
  }

  @override
  String get pwaKeepScreenAwakeBanner =>
      'PWA: ține ecranul aprins · auto-salvare activă';

  @override
  String recoveredGpxBanner(int count) {
    return 'Traseu GPX recuperat ($count pct)';
  }

  @override
  String get trimAndSaveBtn => 'Trim & Salvează';

  @override
  String get openSnowMapPistesTooltip => 'Pârtii OpenSnowMap';

  @override
  String get myLocationGpsTooltip => 'Locația mea (GPS)';

  @override
  String get stopGpxBtn => 'Stop GPX';

  @override
  String get recGpxBtn => 'Rec GPX';

  @override
  String get pin3mBtn => 'Pin 3m';

  @override
  String get pinLocationBtn => 'Locație';

  @override
  String get manageUsersPageTitle => 'Instructori & Aprobări';

  @override
  String get manageUsersSearchHint => 'Caută după nume, email sau telefon...';

  @override
  String manageUsersTabPending(int count) {
    return 'În așteptare ($count)';
  }

  @override
  String manageUsersTabActive(int count) {
    return 'Activi ($count)';
  }

  @override
  String manageUsersTabBlocked(int count) {
    return 'Blocate ($count)';
  }

  @override
  String get manageUsersEmptyPending =>
      'Nu există cereri de aprobare în așteptare.';

  @override
  String get manageUsersEmptyActive => 'Nu există conturi active.';

  @override
  String get manageUsersEmptyBlocked => 'Nu există conturi blocate.';

  @override
  String get manageUsersNoSearchResults =>
      'Niciun cont găsit pentru căutarea ta.';

  @override
  String get blockedBadge => 'BLOCAT';

  @override
  String get blockAccountMenu => 'Blochează contul';

  @override
  String get unblockAccountBtn => 'Deblochează';

  @override
  String get deleteProfileBtn => 'Șterge';

  @override
  String get unblockDialogTitle => 'Deblochezi contul?';

  @override
  String unblockDialogBody(String name, String email) {
    return '$name ($email) va fi deblocat și va reveni în starea de cont neverificat, putând introduce din nou un cod de tabără.';
  }

  @override
  String get unblockConfirmBtn => 'Deblochează';

  @override
  String accountUnblockedSnack(String name) {
    return '$name a fost deblocat ✓';
  }

  @override
  String get deleteBlockedDialogTitle => 'Ștergi profilul blocat?';

  @override
  String deleteBlockedDialogBody(String name, String email) {
    return 'Această acțiune șterge profilul $name ($email) din baza de date a aplicației (Firestore) și eliberează numărul de telefon.\n\nNotă: credențialele Firebase Auth (email/parolă) rămân până la ștergerea din Firebase Console sau din Web Admin.';
  }

  @override
  String get deleteBlockedConfirmBtn => 'Șterge profilul';

  @override
  String profileDeletedSnack(String name) {
    return 'Profilul $name a fost șters.';
  }

  @override
  String get directJoinToggleTitle => 'Înrolare directă instructori';

  @override
  String get directJoinToggleSubtitle =>
      'Instructorii cu acest cod intră direct în tabără, fără aprobare manuală. Modificările pot fi anulate ulterior per instructor în Web Admin.';

  @override
  String get directJoinActiveBadge => 'Înrolare directă';

  @override
  String pendingDirectEnrolledSnack(String campName) {
    return 'Cont activat și înrolat direct în $campName ✓';
  }

  @override
  String get pendingShortBlockBtn => 'Blochează';

  @override
  String get retry => 'Reîncearcă';

  @override
  String get refresh => 'Actualizează';

  @override
  String manageUsersTabDeactivated(int count) {
    return 'Dezactivate ($count)';
  }

  @override
  String get manageUsersEmptyDeactivated => 'Nu există conturi dezactivate.';

  @override
  String get deactivatedBadge => 'DEZACTIVAT';

  @override
  String get reactivateAccountBtn => 'Reactivează';

  @override
  String get reactivateDialogTitle => 'Reactivezi contul?';

  @override
  String reactivateDialogBody(String name, String email) {
    return '$name ($email) va primi din nou acces în aplicație și la taberele în care este înrolat.';
  }

  @override
  String get reactivateConfirmBtn => 'Reactivează';

  @override
  String accountReactivatedSnack(String name) {
    return '$name a fost reactivat ✓';
  }

  @override
  String accountDeactivatedSnack(String name) {
    return '$name a fost dezactivat.';
  }

  @override
  String get pendingDeactivatedTitle => 'Cont dezactivat';

  @override
  String get pendingDeactivatedHeadline =>
      'Contul tău a fost dezactivat temporar';

  @override
  String get pendingDeactivatedBody =>
      'Accesul tău în aplicația PdF Points a fost suspendat de un administrator. Contactează administratorul pentru reactivarea contului.';

  @override
  String get accountStatusDeactivatedTitle => 'Cont dezactivat';

  @override
  String accountStatusDeactivatedBody(String name) {
    return 'Contul lui $name este dezactivat și nu mai poate accesa aplicația.\n\nUn Admin îl poate reactiva din Setări → Instructori & Aprobări → tab Dezactivate.';
  }

  @override
  String accountStatusDeactivatedBodyBy(String name, String by) {
    return 'Contul lui $name este dezactivat (de către $by) și nu mai poate accesa aplicația.\n\nUn Admin îl poate reactiva din Setări → Instructori & Aprobări → tab Dezactivate.';
  }

  @override
  String get accountStatusBlockedTitle => 'Cont blocat';

  @override
  String accountStatusBlockedBody(String name) {
    return 'Contul lui $name este blocat și nu are acces în aplicația instructorilor.\n\nUn Admin îl poate debloca sau șterge din Setări → Instructori & Aprobări → tab Blocate.';
  }

  @override
  String get accountStatusTooltipDeactivated =>
      'Cont dezactivat — apasă pentru detalii';

  @override
  String get accountStatusTooltipBlocked =>
      'Cont blocat — apasă pentru detalii';

  @override
  String get closeBtn => 'Închide';

  @override
  String get showCodeTooltip => 'Arată codul';

  @override
  String get hideCodeTooltip => 'Ascunde codul';

  @override
  String get codeCopiedHiddenSnack => 'Cod invitație copiat în clipboard ✓';

  @override
  String get campCreatedHiddenSnack => 'Tabără creată ✓';

  @override
  String get inviteCodeErrEmpty => 'Introdu codul de invitație.';

  @override
  String get inviteCodeErrLength =>
      'Codul trebuie să aibă între 3 și 32 de caractere.';

  @override
  String get inviteCodeErrChars =>
      'Folosește doar litere (a-z), cifre, \'-\' sau \'_\' (fără spații, diacritice sau \'/\').';

  @override
  String get inviteCodeHelperHint =>
      '3–32 caractere: litere, cifre, \'-\' sau \'_\' (fără spații)';

  @override
  String get lockCampToggleTitle => 'Blochează tabăra (doar citire)';

  @override
  String get lockCampToggleSubtitle =>
      'Instructorii nu mai pot adăuga sau modifica urcări și participanți în această tabără.';

  @override
  String get settingsSlopeHeader => 'PÂRTIE & TARIFE';

  @override
  String get liftPointsSettingsTitle => 'Puncte instalații (azi)';

  @override
  String liftPointsConfirmedProgress(int confirmed, int total) {
    return '$confirmed/$total confirmate azi';
  }

  @override
  String get liftPointsScreenTitle => 'Puncte instalații';

  @override
  String get liftPointsScreenSubtitle =>
      'Confirmă sau ajustează punctele de azi pentru instalațiile din Poiana Brașov. Modificările se sincronizează live pentru toți instructorii.';

  @override
  String get liftUnverifiedTodayBadge => 'Neverificat azi';

  @override
  String liftConfirmedByLabel(String name) {
    return 'Confirmat de $name';
  }

  @override
  String get liftConfirmedTodayLabel => 'Confirmat azi';

  @override
  String liftUsedTodayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count urcări azi',
      one: '1 urcare azi',
    );
    return '$_temp0';
  }

  @override
  String get confirmBtn => 'Confirmă';

  @override
  String confirmAllUnverifiedBtn(int count) {
    return 'Confirmă toate neconfirmate ($count)';
  }

  @override
  String allLiftsConfirmedTodayBanner(int total) {
    return 'Toate cele $total instalații sunt confirmate pentru azi';
  }

  @override
  String liftPointConfirmedSnack(String liftName, int points, String unit) {
    return '$liftName confirmat la $points $unit';
  }

  @override
  String liftPointUpdatedWithEventsSnack(
    String liftName,
    int points,
    String unit,
    int count,
  ) {
    return '$liftName → $points $unit (actualizate și $count urcări de azi)';
  }

  @override
  String allLiftsConfirmedSnack(int count) {
    return 'Am confirmat $count instalații pentru azi';
  }

  @override
  String get resetLiftPointsDefaultsMenu => 'Resetează la valorile implicite';

  @override
  String get resetLiftPointsDialogTitle =>
      'Resetezi punctele la valorile implicite?';

  @override
  String get resetLiftPointsDialogBody =>
      'Toate instalațiile din Poiana Brașov vor reveni la tarifele standard și vor fi marcate ca confirmate pentru azi.';

  @override
  String resetLiftPointsDialogWithEventsBody(int count, String campName) {
    return 'Toate instalațiile vor reveni la tarifele standard. Există $count urcări de azi în „$campName” cu puncte diferite — vrei să le actualizezi și pe ele?';
  }

  @override
  String get resetBtn => 'Resetează';

  @override
  String get resetOnlyFutureBtn => 'Doar pe viitor';

  @override
  String get resetAndUpdateTodayBtn => 'Resetează & actualizează azi';

  @override
  String get liftPointsResetSnack =>
      'Punctele au fost resetate la valorile implicite';

  @override
  String liftPointsResetWithEventsSnack(int count) {
    return 'Puncte resetate și $count urcări de azi actualizate';
  }

  @override
  String get retroactiveUpdateTitle => 'Actualizezi și urcările de azi?';

  @override
  String retroactiveUpdateBody(
    int count,
    String liftName,
    String campName,
    int oldPoints,
    int newPoints,
    String unit,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count urcări înregistrate',
      one: '1 urcare înregistrată',
    );
    return 'Există deja $_temp0 azi pentru $liftName în „$campName”.\n\nVrei să actualizezi punctele de la $oldPoints la $newPoints $unit și pentru aceste urcări?';
  }

  @override
  String get retroactiveOnlyFutureBtn => 'Doar urcările viitoare';

  @override
  String retroactiveUpdateBothBtn(int count) {
    return 'Actualizează și azi ($count)';
  }

  @override
  String skiDayShortLabel(int number) {
    return 'Z$number';
  }

  @override
  String totalForDayLabel(int number) {
    return 'Total Z$number';
  }

  @override
  String get offlineMapSettingsTitle => 'Hartă Poiana Brașov offline';

  @override
  String get offlineMapSheetTitle => 'Hartă Poiana Brașov offline';

  @override
  String get offlineMapNotDownloadedShort =>
      'Descarcă harta & pârtiile (~15 MB)';

  @override
  String offlineMapCachedShort(String mb, int tiles) {
    return 'Salvată offline · $mb MB ($tiles tile-uri)';
  }

  @override
  String get offlineMapEmptyStatus => 'Harta offline nu este descărcată';

  @override
  String offlineMapReadyStatus(String mb, int tiles) {
    return 'Salvată offline · $mb MB ($tiles tile-uri)';
  }

  @override
  String offlineMapPartialStatus(int cached, int total, String mb) {
    return 'Parțial salvată · $cached/$total tile-uri ($mb MB)';
  }

  @override
  String get offlineMapDescription =>
      'Descarcă harta OpenStreetMap și stratul de pârtii OpenSnowMap pentru Poiana Brașov & Postăvarul (zoom 13–16), ca să funcționeze complet fără semnal pe pârtie.';

  @override
  String offlineMapDownloadingProgress(int completed, int total) {
    return 'Se descarcă... $completed/$total tile-uri';
  }

  @override
  String get offlineMapDownloadBtn => 'Descarcă harta Poiana Brașov offline';

  @override
  String get offlineMapRedownloadBtn => 'Actualizează harta offline';

  @override
  String offlineMapClearCacheBtn(String mb) {
    return 'Șterge cache-ul offline ($mb MB)';
  }

  @override
  String offlineMapDownloadDoneSnack(String mb) {
    return 'Hartă Poiana Brașov salvată offline ($mb MB)';
  }

  @override
  String get offlineMapClearedSnack => 'Cache-ul hărții offline a fost șters';

  @override
  String get offlineMapWebUnsupported =>
      'Cache-ul offline pe disc este disponibil în aplicația Android / iOS.';

  @override
  String get gpxDetectedPistesTitle => 'Pârtii detectate (Poiana Brașov)';

  @override
  String get gpxMissedLiftSuggestionTitle => 'Urcare GPX nebifată manual';

  @override
  String gpxMissedLiftSuggestionBody(String liftName, String time) {
    return 'GPX arată o urcare cu $liftName la $time nebifată manual — adaugi pentru grupă?';
  }

  @override
  String get gpxAddMissedLiftBtn => 'Adaugă pentru grupă';

  @override
  String gpxMissedLiftAddedSnack(String liftName, int count) {
    return 'Urcare $liftName adăugată pentru $count persoane din grupă';
  }

  @override
  String get mapOrientationPostavaruUpTooltip =>
      'Orientare: Vârful Postăvarul sus';

  @override
  String get mapOrientationNorthUpTooltip => 'Orientare: Nord sus';

  @override
  String get mapBaseVectorTooltip => 'Hartă: Alpină 3D (Vector)';

  @override
  String get mapBaseSatelliteTooltip => 'Hartă: Satelit HD';

  @override
  String get mapSkiExplorerChip => 'Pârtii & Instalații';

  @override
  String get mapSkiExplorerTitle => 'Pârtii, Instalații & Repere';

  @override
  String get mapExplorerTabPistes => 'Pârtii';

  @override
  String get mapExplorerTabLifts => 'Instalații';

  @override
  String get mapExplorerTabLandmarks => 'Repere';

  @override
  String get mapPisteDiffBlue => 'Ușoară (Albastru)';

  @override
  String get mapPisteDiffRed => 'Medie (Roșu)';

  @override
  String get mapPisteDiffBlack => 'Dificilă (Negru)';

  @override
  String get mapLiftKindCableCar => 'Telecabină';

  @override
  String get mapLiftKindGondola => 'Telegondolă';

  @override
  String get mapLiftKindChair => 'Telescaun';

  @override
  String get mapLiftKindPlatter => 'Teleschi';

  @override
  String get mapLandmarkMeetingPoint => 'Punct de întâlnire';

  @override
  String get mapLandmarkParkingHint => 'Punct de întâlnire · Parcare microbuze';

  @override
  String get mapLandmarkRescueHint => 'Punct de întâlnire · Salvamont';

  @override
  String get mapLandmarkPeakHint => 'Vârf montan · Masivul Postăvarul';

  @override
  String get mapClearSelectionTooltip => 'Elimină selecția';

  @override
  String get mapStartTopPin => 'Sus';

  @override
  String get mapFinishBasePin => 'Bază';

  @override
  String get gpxBackDialogTitle => 'Închizi editorul GPX?';

  @override
  String get gpxBackDialogBodyDraft =>
      'Traseul nu a fost salvat încă. Îl poți păstra ca draft și îl poți edita mai târziu din „Traseele mele GPX”.';

  @override
  String get gpxBackDialogBodyReTrim =>
      'Modificările de trim nu au fost salvate încă.';

  @override
  String get gpxBackContinueBtn => 'Continuă editarea';

  @override
  String get gpxBackKeepDraftBtn => 'Păstrează ca draft';

  @override
  String get gpxBackDiscardChangesBtn => 'Renunță la modificări';

  @override
  String get gpxKeptAsDraftSnack => 'Păstrat ca draft în Traseele mele GPX.';

  @override
  String get gpxHistorySettingsTitle => 'Traseele mele GPX';

  @override
  String get gpxHistoryScreenTitle => 'Traseele mele GPX';

  @override
  String gpxHistoryDraftsBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count draft-uri nesalvate',
      one: '1 draft nesalvat',
    );
    return '$_temp0';
  }

  @override
  String gpxHistorySavedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trasee salvate',
      one: '1 traseu salvat',
    );
    return '$_temp0';
  }

  @override
  String get gpxHistoryEmptyShort => 'Niciun traseu înregistrat încă';

  @override
  String gpxHistoryDraftsHeader(int count) {
    return 'Draft-uri nesalvate ($count)';
  }

  @override
  String gpxHistorySavedHeader(int count) {
    return 'Trasee salvate ($count)';
  }

  @override
  String gpxHistoryDraftPointsLabel(int count) {
    return '$count pct · nesalvat';
  }

  @override
  String get gpxHistorySoloTag => 'Solo';

  @override
  String get gpxHistoryCampTag => 'Tabără';

  @override
  String get gpxHistoryReTrimBtn => 'Re-Trim';

  @override
  String get gpxHistoryDeleteTitle => 'Ștergi traseul GPX?';

  @override
  String gpxHistoryDeleteBody(String name) {
    return 'Sigur vrei să ștergi definitiv „$name”?';
  }

  @override
  String get gpxHistoryDeletedSnack => 'Traseul GPX a fost șters.';

  @override
  String get gpxDraftDeletedSnack => 'Draft-ul GPX a fost șters.';

  @override
  String get gpxHistoryEmptyTitle => 'Niciun traseu GPX încă';

  @override
  String get gpxHistoryEmptySubtitle =>
      'Pornește „Rec GPX” din tab-ul Hartă pentru a înregistra coborârile. Orice înregistrare oprită apare automat aici chiar dacă închizi modalul din greșeală.';

  @override
  String get gpxHistoryGoToMapBtn => 'Deschide Harta';

  @override
  String get gpxHistoryColleaguesHint =>
      'Traseele colegilor din tabără pot fi văzute din iconița Trasee de pe Hartă.';

  @override
  String get gpxReTrimTitle => 'Editează & Re-Trim GPX';

  @override
  String get gpxNotifRecordingTitle => 'PdF Points · Înregistrare GPX';

  @override
  String get gpxNotifRecordingBody =>
      'GPS activ în fundal — traseul se salvează automat local.';

  @override
  String get gpxNotifPinTitle => 'PdF Points · Pin locație (3 min)';

  @override
  String get gpxNotifPinBody =>
      'Poziția ta se actualizează discret pentru colegi.';

  @override
  String get gpxNotifChannelName => 'PdF Points GPS & GPX';

  @override
  String get gpsStreamLostNotice =>
      'Semnal GPS pierdut temporar — reîncerc automat.';

  @override
  String get gpsStreamStartFailedNotice =>
      'Nu am putut porni fluxul GPS. Verifică permisiunile de locație.';

  @override
  String get gpxBatteryTipBanner =>
      'Pentru GPX fără întreruperi: Baterie → Nerestricționat';

  @override
  String get gpxBatteryFixBtn => 'Setări';

  @override
  String get myGroupNoGroupLiveTitle => 'Nu ai încă o grupă';

  @override
  String myGroupCreateForCampSubtitle(String campName) {
    return 'Creează-ți grupa pentru tabăra în curs ($campName) ca să începi să adaugi puncte.';
  }

  @override
  String get myGroupCreateMultiLiveSubtitle =>
      'Alege tabăra în curs și creează-ți grupa ca să începi să adaugi puncte.';

  @override
  String get myGroupNoLiveCampTitle => 'Nicio tabără în curs';

  @override
  String myGroupNextCampSubtitle(String campName, String period) {
    return 'Următoarea tabără: $campName ($period). O poți deschide din Tabere dacă vrei să pregătești grupa din timp.';
  }

  @override
  String get myGroupNoUpcomingSubtitle =>
      'Deschide sau alătură-te unei tabere din tab-ul Tabere.';

  @override
  String get myGroupPickLiveTitle => 'Alege grupa ta în curs';

  @override
  String get myGroupPickLiveSubtitle =>
      'Ai grupe active în mai multe tabere în curs.';

  @override
  String get createGroupChooseCampTitle => 'Pentru ce tabără creezi grupa?';

  @override
  String get createGroupChooseCampSubtitle =>
      'Selectează tabăra în curs pentru noua ta grupă.';

  @override
  String get createGroupStepContinue => 'Continuă';

  @override
  String get groupActionsMenuTooltip => 'Opțiuni grupă';

  @override
  String get renameGroupAction => 'Redenumește grupa';

  @override
  String get deleteGroupAction => 'Șterge grupa';

  @override
  String get renameGroupDialogTitle => 'Redenumește grupa';

  @override
  String groupRenamedSnack(String name) {
    return 'Grupa a fost redenumită în „$name” ✓';
  }

  @override
  String deleteGroupDialogTitle(String name) {
    return 'Ștergi grupa „$name”?';
  }

  @override
  String get deleteGroupEmptyBody =>
      'Grupa nu are elevi. Poți anula imediat acțiunea dacă te răzgândești.';

  @override
  String deleteGroupWithStudentsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elevi vor deveni neasignați',
      one: '1 elev va deveni neasignat',
    );
    return '$_temp0 și va putea fi preluat de alt instructor. Punctele de teleschi deja salvate rămân intacte.';
  }

  @override
  String groupDeletedSnack(String name) {
    return 'Grupa „$name” a fost ștearsă';
  }

  @override
  String groupRestoredSnack(String name) {
    return 'Grupa „$name” a fost restaurată ✓';
  }
}
