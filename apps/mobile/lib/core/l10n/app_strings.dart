enum AppLang { ro, en }

class AppStrings {
  final AppLang lang;
  const AppStrings(this.lang);

  bool get isRo => lang == AppLang.ro;

  String get appTitle => 'PdF Points';
  String get subtitleLogin => isRo
      ? 'Aplicația offline-first a instructorilor pentru tabere ski & snowboard'
      : 'Offline-first instructor app for ski & snowboard camps';

  // Auth
  String get email => 'Email';
  String get password => isRo ? 'Parolă' : 'Password';
  String get firstName => isRo ? 'Prenume' : 'First Name';
  String get lastName => isRo ? 'Nume' : 'Last Name';
  String get signIn => isRo ? 'Autentificare' : 'Sign In';
  String get continueWithGoogle => isRo ? 'Continuă cu Google' : 'Continue with Google';
  String get orDivider => isRo ? 'sau' : 'or';
  String get register => isRo ? 'Creează cont instructor' : 'Create Instructor Account';
  String get switchToRegister => isRo ? 'Nu ai cont? Înregistrează-te' : 'No account? Register';
  String get switchToLogin => isRo ? 'Ai deja cont? Autentifică-te' : 'Already have an account? Sign in';
  String get enterDemoMode => isRo ? 'Intră în Mod Demo (Offline, fără cont)' : 'Try Demo Mode (Offline, no login)';
  String get demoBanner => isRo ? 'Mod Demo Offline' : 'Offline Demo Mode';

  // Camp selection
  String get selectCamp => isRo ? 'Alege Tabăra' : 'Select Camp';
  String get joinWithCode => isRo ? 'Intră cu cod tabără' : 'Join with Camp Code';
  String get campCodeHint => isRo ? 'Cod tabără (ex. pdfiarna)' : 'Camp code (e.g. pdfiarna)';
  String get join => isRo ? 'Intră' : 'Join';
  String get invalidCampCode => isRo ? 'Cod de tabără invalid.' : 'Invalid camp code.';
  String get noCampsYet => isRo ? 'Nu ești înscris încă în nicio tabără.' : 'No camps enrolled yet.';

  // Navigation
  String get tabGroup => isRo ? 'Grupa Mea' : 'My Group';
  String get tabMap => isRo ? 'Hartă & GPX' : 'Map & GPX';
  String get tabGpx => isRo ? 'Trasee GPX' : 'GPX Tracks';
  String get tabSettings => isRo ? 'Setări' : 'Settings';

  // Sync & Status
  String get online => isRo ? 'Online · Sincronizat' : 'Online · Synced';
  String get offline => isRo ? 'Offline · Salvat local' : 'Offline · Saved locally';
  String get campLocked => isRo
      ? 'Tabăra este blocată de admin — editarea nu mai este permisă.'
      : 'Camp is locked by admin — editing is disabled.';

  // Group & Lifts
  String get myCards => isRo ? 'Cartelele mele (sold estimat)' : 'My Cards (est. balance)';
  String get lowBalance => isRo ? 'Sold mic' : 'Low';
  String get addLift => isRo ? 'Adaugă urcare' : 'Add Lift';
  String get whatsappReport => isRo ? 'Raport WhatsApp' : 'WhatsApp Report';
  String get addStudentToGroup => isRo ? 'Adaugă elev în grupă' : 'Add Student to Group';
  String get searchParticipant => isRo ? 'Caută participant...' : 'Search participant...';
  String get selectLift => isRo ? 'Alege instalația' : 'Select Lift';
  String get selectParticipants => isRo ? 'Alege participanții' : 'Select Participants';
  String get next => isRo ? 'Continuă' : 'Next';
  String get back => isRo ? 'Înapoi' : 'Back';
  String get liftCatCableCar => isRo ? 'Telecabină' : 'Cable car';
  String get liftCatGondola => isRo ? 'Gondolă' : 'Gondola';
  String get liftCatChairlift => isRo ? 'Telescaun' : 'Chairlift';
  String get liftCatSkilift => isRo ? 'Teleschi' : 'Ski lift';
  String get addGuestTitle => isRo ? '+ Participant din altă grupă (one-off)' : '+ Guest from another group (one-off)';
  String get cardOverride => isRo ? 'Cartelă folosită (override opțional)' : 'Card used (optional override)';
  String get cardAuto => isRo ? 'Automat (cartela mea A / C)' : 'Automatic (my A / C card)';
  String get pointsPoiana => isRo ? 'Puncte Poiana' : 'Poiana Points';
  String get otherResortRon => isRo ? 'Altă zonă (RON)' : 'Other Resort (RON)';
  String get locationLabel => isRo ? 'Locație (ex. Sinaia, Bâlea)' : 'Location (e.g. Sinaia, Bâlea)';
  String get liftNameLabel => isRo ? 'Mijloc urcare (ex. Telecabină)' : 'Lift / Cable car name';
  String get costRonLabel => isRo ? 'Cost (RON)' : 'Cost (RON)';
  String get paidDirectlyLabel => isRo
      ? 'Plătit direct de participant (0 RON la decont)'
      : 'Paid directly by participant (0 RON camp settlement)';
  String get saveLift => isRo ? 'Salvează urcarea' : 'Save Lift';
  String get duplicateWarningTitle => isRo
      ? 'Posibilă dublură (< 3 min) pentru:'
      : 'Possible duplicate (< 3 min) for:';
  String get saveAnyway => isRo ? 'Salvează oricum' : 'Save anyway';
  String get cancel => isRo ? 'Anulează' : 'Cancel';
  String get copy => isRo ? 'Copiază' : 'Copy';
  String get share => isRo ? 'Trimite / Share' : 'Share';
  String get copied => isRo ? 'Copiat în clipboard ✓' : 'Copied to clipboard ✓';
  String get noLiftsForDay => isRo ? 'Nicio urcare înregistrată în această zi.' : 'No lifts recorded on this day.';
  String get guestBadge => isRo ? 'Altă grupă' : 'Guest';
  String get paidDirectBadge => isRo ? 'Plătit direct' : 'Paid direct';
  String get ptsUnit => isRo ? 'pct' : 'pts';
  String get instructorRole => isRo ? 'Instructor (Cartelă Adult A)' : 'Instructor (Adult A Card)';
  String get moveFromGroupTitle => isRo ? 'Participant în altă grupă' : 'Participant in another group';
  String moveFromGroupBody(String name, String oldGroup) => isRo
      ? '$name este deja în grupa $oldGroup. Vrei să îl muți în grupa ta? Fostul instructor va primi o notificare în aplicație.'
      : '$name is already in group $oldGroup. Move them to your group? The previous instructor will receive an in-app notice.';
  String get move => isRo ? 'Mută' : 'Move';
  String get removeFromGroup => isRo ? 'Scoate din grupa mea' : 'Remove from my group';
  String get removeFromGroupTitle => isRo ? 'Scoate elevul din grupă?' : 'Remove student from group?';
  String removeFromGroupBody(String name, String groupName) => isRo
      ? 'Sigur vrei să îl scoți pe $name din grupa $groupName? Punctele deja înregistrate rămân salvate, iar elevul devine „Nealocat” și poate fi preluat de alt instructor.'
      : 'Are you sure you want to remove $name from group $groupName? Recorded points stay saved and the student becomes Unassigned so another instructor can add them.';
  String get acknowledgeNotice => isRo ? 'Am înțeles' : 'Got it';
  String transferNoticeText(String studentName, String toGroup, String movedBy) => isRo
      ? '$studentName a fost mutat(ă) în grupa $toGroup (de $movedBy).'
      : '$studentName was moved to group $toGroup (by $movedBy).';
  String get createMyGroup => isRo ? 'Creează grupa mea' : 'Create My Group';
  String get groupNameLabel => isRo ? 'Nume grupă (ex. Alex Începători)' : 'Group name (e.g. Alex Beginners)';
  String get groupPhotoLabel => isRo ? 'Poză cu grupa (opțional)' : 'Group photo (optional)';
  String get changeGroupPhoto => isRo ? 'Poză grupă' : 'Group photo';
  String get changeProfilePhoto => isRo ? 'Schimbă poza de profil' : 'Change profile photo';
  String get addMissingStudent => isRo ? '+ Adaugă elev nou (lipsește din listă)' : '+ Add new student (missing from list)';
  String get addedByInstructorBadge => isRo ? 'Adăugat de instructor' : 'Added by instructor';
  String get editStudentDetails => isRo ? 'Editează telefon / notițe' : 'Edit phone / notes';
  String get phoneLabel => isRo ? 'Telefon (opțional)' : 'Phone (optional)';
  String get commentLabel => isRo ? 'Notițe / nivel (opțional)' : 'Notes / level (optional)';
  String get save => isRo ? 'Salvează' : 'Save';

  // Alerts
  String get sendAlert => isRo ? 'Trimite Alertă 1-Tap' : 'Send 1-Tap Alert';
  String get alertLost => isRo ? 'Participant rătăcit' : 'Lost participant';
  String get alertLowPoints => isRo ? 'Fără puncte pe cartelă' : 'Out of card points';
  String get alertMeetup => isRo ? 'Întâlnire la locația mea' : 'Meet at my location';
  String get alertEmergency => isRo ? 'Urgență / Accidentare' : 'Emergency / Injury';
  String get activeAlerts => isRo ? 'Alerte active pe pârtie' : 'Active on-slope alerts';
  String get resolve => isRo ? 'Rezolvă' : 'Resolve';

  // Settings
  String get language => isRo ? 'Limbă / Language' : 'Language / Limbă';
  String get darkMode => isRo ? 'Mod întunecat (Dark Mode)' : 'Dark Mode';
  String get darkModeSub => isRo
      ? 'Light Mode cu contrast mare e recomandat pe pârtie în soare'
      : 'High-contrast Light Mode is recommended in bright snow';
  String get changeCamp => isRo ? 'Schimbă tabăra' : 'Switch Camp';
  String get resetDemo => isRo ? 'Resetează datele Demo' : 'Reset Demo Data';
  String get logout => isRo ? 'Deconectare' : 'Log out';
}
