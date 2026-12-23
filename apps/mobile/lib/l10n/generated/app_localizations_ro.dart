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
  String get phoneHint => '0722 123 456';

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
      'Numărul trebuie să aibă 10 cifre (07xx xxx xxx)';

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
  String get pendingCampCodeLabel => 'Cod de tabără (ex. adulti-3-2027)';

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
  String get addMissingStudent => '+ Adaugă elev nou (lipsește din listă)';

  @override
  String get addedByInstructorBadge => 'Adăugat de instructor';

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
}
