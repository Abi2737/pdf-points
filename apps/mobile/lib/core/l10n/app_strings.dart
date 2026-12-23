import 'dart:ui';

import '../../l10n/generated/app_localizations.dart';

enum AppLang { ro, en }

/// Thin wrapper delegating directly to Flutter's official `gen-l10n`
/// [AppLocalizations] generated from `lib/l10n/app_en.arb` and `app_ro.arb`.
class AppStrings {
  final AppLang lang;
  final AppLocalizations l10n;

  AppStrings(this.lang)
      : l10n = lookupAppLocalizations(Locale(lang == AppLang.en ? 'en' : 'ro'));

  bool get isRo => lang == AppLang.ro;

  String get appTitle => l10n.appTitle;
  String get subtitleLogin => l10n.subtitleLogin;

  // Auth
  String get email => l10n.email;
  String get password => l10n.password;
  String get firstName => l10n.firstName;
  String get lastName => l10n.lastName;
  String get signIn => l10n.signIn;
  String get continueWithGoogle => l10n.continueWithGoogle;
  String get orDivider => l10n.orDivider;
  String get register => l10n.register;
  String get switchToRegister => l10n.switchToRegister;
  String get switchToLogin => l10n.switchToLogin;
  String get enterDemoMode => l10n.enterDemoMode;
  String get demoBanner => l10n.demoBanner;

  // Camp selection
  String get selectCamp => l10n.selectCamp;
  String get joinWithCode => l10n.joinWithCode;
  String get campCodeHint => l10n.campCodeHint;
  String get join => l10n.join;
  String get invalidCampCode => l10n.invalidCampCode;
  String get noCampsYet => l10n.noCampsYet;

  // Navigation
  String get tabGroup => l10n.tabGroup;
  String get tabMap => l10n.tabMapGpx;
  String get tabGpx => l10n.tabGpx;
  String get tabSettings => l10n.tabSettings;

  // Sync & Status
  String get online => l10n.online;
  String get offline => l10n.offline;
  String get campLocked => l10n.campLocked;

  // Group & Lifts
  String get myCards => l10n.myCards;
  String get lowBalance => l10n.lowBalance;
  String get addLift => l10n.addLift;
  String get whatsappReport => l10n.whatsappReport;
  String get addStudentToGroup => l10n.addStudentToGroup;
  String get searchParticipant => l10n.searchParticipant;
  String get selectLift => l10n.selectLift;
  String get selectParticipants => l10n.selectParticipants;
  String get next => l10n.next;
  String get back => l10n.back;
  String get liftCatCableCar => l10n.liftCatCableCar;
  String get liftCatGondola => l10n.liftCatGondola;
  String get liftCatChairlift => l10n.liftCatChairlift;
  String get liftCatSkilift => l10n.liftCatSkilift;
  String get addGuestTitle => l10n.addGuestTitle;
  String get cardOverride => l10n.cardOverride;
  String get cardAuto => l10n.cardAuto;
  String get pointsPoiana => l10n.pointsPoiana;
  String get otherResortRon => l10n.otherResortRon;
  String get locationLabel => l10n.locationLabel;
  String get liftNameLabel => l10n.liftNameLabel;
  String get costRonLabel => l10n.costRonLabel;
  String get paidDirectlyLabel => l10n.paidDirectlyLabel;
  String get saveLift => l10n.saveLift;
  String get duplicateWarningTitle => l10n.duplicateWarningTitle;
  String get saveAnyway => l10n.saveAnyway;
  String get cancel => l10n.cancel;
  String get copy => l10n.copy;
  String get share => l10n.share;
  String get copied => l10n.copied;
  String get noLiftsForDay => l10n.noLiftsForDay;
  String get guestBadge => l10n.guestBadge;
  String get paidDirectBadge => l10n.paidDirectBadge;
  String get ptsUnit => l10n.ptsUnit;
  String get instructorRole => l10n.instructorRole;
  String get moveFromGroupTitle => l10n.moveFromGroupTitle;
  String moveFromGroupBody(String name, String oldGroup) =>
      l10n.moveFromGroupBody(name, oldGroup);
  String get move => l10n.move;
  String get removeFromGroup => l10n.removeFromGroup;
  String get removeFromGroupTitle => l10n.removeFromGroupTitle;
  String removeFromGroupBody(String name, String groupName) =>
      l10n.removeFromGroupBody(name, groupName);
  String get acknowledgeNotice => l10n.acknowledgeNotice;
  String transferNoticeText(String studentName, String toGroup, String movedBy) =>
      l10n.transferNoticeText(studentName, toGroup, movedBy);
  String get createMyGroup => l10n.createMyGroup;
  String get groupNameLabel => l10n.groupNameLabel;
  String get groupPhotoLabel => l10n.groupPhotoLabel;
  String get changeGroupPhoto => l10n.changeGroupPhoto;
  String get changeProfilePhoto => l10n.changeProfilePhoto;
  String get addMissingStudent => l10n.addMissingStudent;
  String get addedByInstructorBadge => l10n.addedByInstructorBadge;
  String get editStudentDetails => l10n.editStudentDetails;
  String get phoneLabel => l10n.phoneOptional;
  String get commentLabel => l10n.commentLabel;
  String get save => l10n.save;

  // Alerts
  String get sendAlert => l10n.sendAlert;
  String get alertLost => l10n.alertLost;
  String get alertLowPoints => l10n.alertLowPoints;
  String get alertMeetup => l10n.alertMeetup;
  String get alertEmergency => l10n.alertEmergency;
  String get alertSent => l10n.alertSent;
  String get activeAlerts => l10n.activeAlerts;
  String get resolve => l10n.resolve;

  // Settings
  String get language => l10n.language;
  String get darkMode => l10n.darkMode;
  String get darkModeSub => l10n.darkModeSub;
  String get switchCamp => l10n.switchCamp;
  String get changeCamp => l10n.changeCamp;
  String get signOut => l10n.signOut;
  String get logout => l10n.signOut;
  String get resetDemoData => l10n.resetDemoData;
}
