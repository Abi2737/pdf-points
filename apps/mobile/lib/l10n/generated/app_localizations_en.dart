// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'PdF Points';

  @override
  String get subtitleLogin =>
      'Offline-first instructor app for ski & snowboard camps';

  @override
  String get instructorsOnlyNotice =>
      'Exclusively for PdF instructors — camp participants check points in the Participant Portal.';

  @override
  String get email => 'Email';

  @override
  String get emailOrPhone => 'Email or Phone';

  @override
  String get emailOrPhoneHint => 'name@example.com or 07xx xxx xxx';

  @override
  String get emailHint => 'name@example.com';

  @override
  String get password => 'Password';

  @override
  String get firstName => 'First Name';

  @override
  String get lastName => 'Last Name';

  @override
  String get phoneRequired => 'Phone (required)';

  @override
  String get phoneOptional => 'Phone (optional)';

  @override
  String get phoneHint => '+40 722 123 456 / +44...';

  @override
  String get signIn => 'Sign In';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get orDivider => 'or';

  @override
  String get register => 'Create Instructor Account';

  @override
  String get switchToRegister => 'No account? Register';

  @override
  String get switchToLogin => 'Already have an account? Sign in';

  @override
  String get signOut => 'Sign out';

  @override
  String get enterDemoMode => 'Try Demo Mode (Offline, no login)';

  @override
  String get demoBanner => 'Offline Demo Mode';

  @override
  String get authDeletedBanner =>
      'Your previous verification request was removed. You can sign in again or contact your camp manager.';

  @override
  String get authBiometricTitle => 'Quick Unlock';

  @override
  String authWelcomeBack(String name) {
    return 'Welcome back, $name!';
  }

  @override
  String authBiometricSubtitle(String name) {
    return 'Use Fingerprint / Face ID to continue as $name';
  }

  @override
  String get authBiometricReason => 'Authenticate to unlock PdF Points';

  @override
  String get authBiometricButton => 'Unlock with Fingerprint / Face ID';

  @override
  String get authBiometricSwitchAccount => 'Switch account / Full sign out';

  @override
  String get authErrBiometricFailed =>
      'Biometric verification was cancelled or failed. Please try again.';

  @override
  String get authErrFirebaseUnavailable =>
      'Firebase is currently unavailable. Please check your connection and retry.';

  @override
  String get authErrPhoneNotFound =>
      'No account found for this phone number. Check the number or sign in with email.';

  @override
  String get authErrPhoneInUse =>
      'This phone number is already linked to another account.';

  @override
  String get authErrGoogleOnly =>
      'This account uses Google Sign-In (no password set). Tap \"Continue with Google\" below.';

  @override
  String get authErrUnauthorizedDomain =>
      'Current domain is not authorized in Firebase Auth. Add \"abi2737.github.io\" in Firebase Console → Authentication → Settings → Authorized domains.';

  @override
  String get authErrGoogleNotEnabled =>
      'Google Sign-In is not enabled yet in Firebase Console (Authentication → Sign-in method → Google).';

  @override
  String get authErrEmailInUse =>
      'An account with this email already exists. Sign in with its password or use another email.';

  @override
  String get authErrInvalidEmail => 'The email address is not valid.';

  @override
  String get authErrWeakPassword =>
      'Password is too weak. Use at least 6 characters.';

  @override
  String get authErrTooManyRequests =>
      'Too many attempts. Please wait a moment and try again.';

  @override
  String get authErrNetwork =>
      'No internet connection. Check your network and try again.';

  @override
  String get authErrPermissionDenied =>
      'Firestore permission denied. Make sure the latest rules are published in Firebase Console.';

  @override
  String get authErrInvalidCredentials => 'Incorrect email/phone or password.';

  @override
  String get valEnterFirstName => 'Enter first name';

  @override
  String get valEnterLastName => 'Enter last name';

  @override
  String get valMin2Letters => 'At least 2 letters';

  @override
  String get valLettersOnly => 'Letters only, no digits';

  @override
  String get valPhoneRequired => 'Phone number is required';

  @override
  String get valPhoneInvalid => 'Invalid phone format (e.g. +40 722 123 456)';

  @override
  String get valPhoneInvalidRo40 => 'Invalid +40 number (9 digits after +40)';

  @override
  String get valPhoneInvalidRo10 =>
      '10 digits for RO (07xx...) or use +country code (e.g. +44...)';

  @override
  String get valPhoneTooShort => 'Too short (min. 8 digits)';

  @override
  String get valPhoneTooLong => 'Too long (max. 15 digits)';

  @override
  String get valEmailRequired => 'Enter your email address';

  @override
  String get valEmailInvalid => 'Invalid email (e.g. name@domain.com)';

  @override
  String get valLoginIdRequired => 'Enter your email or phone number';

  @override
  String get valPasswordRequired => 'Enter your password';

  @override
  String get valPasswordMin6 => 'At least 6 characters';

  @override
  String get pendingVerificationSubtitle => 'Instructor Verification';

  @override
  String get pendingBadgeWaiting => 'AWAITING APPROVAL';

  @override
  String get pendingBadgeUnverified => 'UNVERIFIED ACCOUNT';

  @override
  String get pendingStepAccount => 'Account';

  @override
  String get pendingStepCampCode => 'Camp code';

  @override
  String get pendingStepApproval => 'Approval';

  @override
  String pendingGreeting(String name) {
    return 'Hi, $name!';
  }

  @override
  String get pendingGreetingFallback => 'Hi!';

  @override
  String get pendingHeroWaitingSubtitle =>
      'Your request is live. As soon as the camp manager approves it, the app unlocks automatically.';

  @override
  String get pendingHeroCodeSubtitle =>
      'To keep camp data private, enter your camp code so the camp manager can approve your account.';

  @override
  String get pendingStep2Title => 'Step 2 · Camp Code';

  @override
  String get pendingChangeCodeTitle => 'Change camp code';

  @override
  String get pendingStep2Subtitle =>
      'Get the code from the camp WhatsApp group.';

  @override
  String get pendingCampCodeLabel => 'Camp code (e.g. pdf2027)';

  @override
  String get pendingSubmitRequest => 'Submit Verification Request';

  @override
  String get pendingBackToWaiting => 'Back to waiting status';

  @override
  String get pendingWaitingTitle => 'Request submitted';

  @override
  String get pendingWaitingSubtitle => 'Waiting for camp manager approval';

  @override
  String get pendingRequestedCampLabel => 'Requested camp';

  @override
  String get pendingAutoUnlockNote =>
      'No need to refresh — once the camp manager or admin approves your account, you will enter the camp automatically.';

  @override
  String pendingWaitingBody(String campName) {
    return 'Your request for $campName is visible to the camp manager and admins. Keep this page open or return later — access unlocks automatically.';
  }

  @override
  String get pendingChangeCampCode => 'Change camp code';

  @override
  String get pendingDetailsTitle => 'Your Details (required for approval)';

  @override
  String get pendingDetailsSubtitle =>
      'Camp managers see your name and phone when reviewing your request.';

  @override
  String get pendingSaveDetails => 'Save details';

  @override
  String get pendingSavedShort => 'Saved ✓';

  @override
  String get pendingDetailsSaved => 'Profile details saved ✓';

  @override
  String pendingRequestSent(String campName) {
    return 'Verification request sent for $campName ✓';
  }

  @override
  String pendingRejectedTitle(String campName) {
    return 'Request rejected for $campName';
  }

  @override
  String get pendingRejectedBody =>
      'Your personal details are still saved below. You can enter another camp code or contact the camp organizer.';

  @override
  String get pendingBlockedTitle => 'Access Restricted';

  @override
  String get pendingBlockedHeadline => 'Instructors-Only App';

  @override
  String get pendingBlockedBody =>
      'This account has been blocked by an administrator because PdF Points is reserved exclusively for PdF instructors. If you are a camp participant, please use the Participant Portal. If you think this is a mistake, contact your camp administrator.';

  @override
  String get pendingErrIncompleteProfile =>
      'Please complete your First Name, Last Name, and Phone below first.';

  @override
  String get pendingErrEmptyCode =>
      'Please enter the camp code received from the organizer.';

  @override
  String get pendingErrExpiredCode =>
      'This camp code has expired. Ask the camp manager for an active code.';

  @override
  String get pendingErrPhoneInUse =>
      'This phone number is already linked to another account.';

  @override
  String get pendingErrInvalidCode =>
      'Invalid camp code. Please double-check the code received from the organizer.';

  @override
  String get pendingErrAccountBlocked =>
      'This account has been blocked by an administrator.';

  @override
  String get pendingErrSubmitFailed =>
      'Could not submit request. Please check the code or your internet connection.';

  @override
  String get pendingErrSaveProfileFailed =>
      'Could not save details. Please try again.';

  @override
  String openCampNamed(String name) {
    return 'Open: $name';
  }

  @override
  String get browseCamps => 'Browse Camps';

  @override
  String pendingRequestsTitle(int count) {
    return 'Activation Requests · $count';
  }

  @override
  String get pendingRequestsSubtitle =>
      'Instructors who entered a camp code and are waiting for approval.';

  @override
  String get pendingBadge => 'PENDING';

  @override
  String get pendingApproveEnroll => 'Approve & Enroll';

  @override
  String get pendingRejectBtn => 'Reject';

  @override
  String get pendingBlockBtn => 'Block';

  @override
  String pendingApprovedSnack(String name) {
    return '$name approved and enrolled in camp ✓';
  }

  @override
  String pendingRejectedSnack(String name) {
    return 'Request for $name was rejected.';
  }

  @override
  String pendingBlockedSnack(String name) {
    return 'Account $name has been blocked.';
  }

  @override
  String get rejectPendingDialogTitle => 'Reject activation request?';

  @override
  String rejectPendingDialogBody(String name, String email, String campName) {
    return 'The request from $name ($email) for $campName will be rejected. Their account and personal details will be preserved so they can enter another camp code if needed.';
  }

  @override
  String get rejectPendingConfirm => 'Reject request';

  @override
  String get blockPendingDialogTitle => 'Block this account?';

  @override
  String blockPendingDialogBody(String name, String email) {
    return 'Are you sure you want to block $name ($email)? They will no longer be able to submit camp requests (recommended if a participant created an account by mistake). An admin can unblock or permanently delete it later in Web Admin.';
  }

  @override
  String get blockPendingConfirm => 'Block account';

  @override
  String get timeJustNow => 'just now';

  @override
  String timeMinutesAgo(int minutes) {
    return '${minutes}m ago';
  }

  @override
  String timeHoursAgo(int hours) {
    return '${hours}h ago';
  }

  @override
  String timeDaysAgo(int days) {
    return '${days}d ago';
  }

  @override
  String get selectCamp => 'Select Camp';

  @override
  String get allCamps => 'All Camps';

  @override
  String get myCamps => 'My Camps';

  @override
  String get joinWithCode => 'Join with Camp Code';

  @override
  String get campCodeHint => 'Camp code (e.g. pdfiarna)';

  @override
  String get join => 'Join';

  @override
  String get invalidCampCode => 'Invalid camp code.';

  @override
  String get noCampsYet => 'No camps enrolled yet.';

  @override
  String get tabGroup => 'My Group';

  @override
  String get tabCamps => 'Camps';

  @override
  String get tabMap => 'Map';

  @override
  String get tabMapGpx => 'Map & GPX';

  @override
  String get tabGpx => 'GPX Tracks';

  @override
  String get tabSettings => 'Settings';

  @override
  String get noActiveCampTitle => 'No active camp selected';

  @override
  String get noActiveCampSubtitle =>
      'Open a camp from the Camps tab to start logging lifts for your group.';

  @override
  String get openCampsTab => 'Open Camps';

  @override
  String get online => 'Online · Synced';

  @override
  String get offline => 'Offline · Saved locally';

  @override
  String get campLocked => 'Camp is locked by admin — editing is disabled.';

  @override
  String get myCards => 'My Cards (est. balance)';

  @override
  String get lowBalance => 'Low';

  @override
  String get addLift => 'Add Lift';

  @override
  String get whatsappReport => 'WhatsApp Report';

  @override
  String get addStudentToGroup => 'Add Student to Group';

  @override
  String get searchParticipant => 'Search participant...';

  @override
  String get selectLift => 'Select Lift';

  @override
  String get selectParticipants => 'Select Participants';

  @override
  String get next => 'Next';

  @override
  String get back => 'Back';

  @override
  String get liftCatCableCar => 'Cable car';

  @override
  String get liftCatGondola => 'Gondola';

  @override
  String get liftCatChairlift => 'Chairlift';

  @override
  String get liftCatSkilift => 'Ski lift';

  @override
  String get addGuestTitle => '+ Guest from another group (one-off)';

  @override
  String get cardOverride => 'Card used (optional override)';

  @override
  String get cardAuto => 'Automatic (my A / C card)';

  @override
  String get pointsPoiana => 'Poiana Points';

  @override
  String get otherResortRon => 'Other Resort (RON)';

  @override
  String get locationLabel => 'Location (e.g. Sinaia, Bâlea)';

  @override
  String get liftNameLabel => 'Lift / Cable car name';

  @override
  String get costRonLabel => 'Cost (RON)';

  @override
  String get paidDirectlyLabel =>
      'Paid directly by participant (0 RON camp settlement)';

  @override
  String get saveLift => 'Save Lift';

  @override
  String get duplicateWarningTitle => 'Possible duplicate (< 3 min) for:';

  @override
  String get saveAnyway => 'Save anyway';

  @override
  String get cancel => 'Cancel';

  @override
  String get clear => 'Clear';

  @override
  String get delete => 'Delete';

  @override
  String get copy => 'Copy';

  @override
  String get share => 'Share';

  @override
  String get copied => 'Copied to clipboard ✓';

  @override
  String get noLiftsForDay => 'No lifts recorded on this day.';

  @override
  String get guestBadge => 'Guest';

  @override
  String get paidDirectBadge => 'Paid direct';

  @override
  String get ptsUnit => 'pts';

  @override
  String get instructorRole => 'Instructor (Adult A Card)';

  @override
  String get moveFromGroupTitle => 'Participant in another group';

  @override
  String moveFromGroupBody(String name, String oldGroup) {
    return '$name is already in group $oldGroup. Move them to your group? The previous instructor will receive an in-app notice.';
  }

  @override
  String get move => 'Move';

  @override
  String get removeFromGroup => 'Remove from my group';

  @override
  String get removeFromGroupTitle => 'Remove student from group?';

  @override
  String removeFromGroupBody(String name, String groupName) {
    return 'Are you sure you want to remove $name from group $groupName? Recorded points stay saved and the student becomes Unassigned so another instructor can add them.';
  }

  @override
  String get acknowledgeNotice => 'Got it';

  @override
  String transferNoticeText(
    String studentName,
    String toGroup,
    String movedBy,
  ) {
    return '$studentName was moved to group $toGroup (by $movedBy).';
  }

  @override
  String get createMyGroup => 'Create My Group';

  @override
  String get groupNameLabel => 'Group name (e.g. Alex Beginners)';

  @override
  String get groupPhotoLabel => 'Group photo (optional)';

  @override
  String get changeGroupPhoto => 'Group photo';

  @override
  String get changeProfilePhoto => 'Change profile photo';

  @override
  String get addMissingStudent => 'Add new student (missing from list)';

  @override
  String get addMissingStudentCompact => 'Add new student';

  @override
  String get addedByInstructorBadge => 'Added by instructor';

  @override
  String addedByNamedBadge(String name) {
    return 'Added by $name';
  }

  @override
  String get editStudentDetails => 'Edit phone / notes';

  @override
  String get commentLabel => 'Notes / level (optional)';

  @override
  String get save => 'Save';

  @override
  String get sendAlert => 'Send 1-Tap Alert';

  @override
  String get alertLost => 'Lost participant';

  @override
  String get alertLowPoints => 'Out of card points';

  @override
  String get alertMeetup => 'Meet at my location';

  @override
  String get alertEmergency => 'Emergency / Injury';

  @override
  String get alertSent => 'Alert sent to all instructors ✓';

  @override
  String get activeAlerts => 'Active Alerts';

  @override
  String get resolve => 'Resolve';

  @override
  String get language => 'Language';

  @override
  String get darkMode => 'Dark Mode';

  @override
  String get settingsPreferencesHeader => 'PREFERENCES';

  @override
  String get settingsAccountHeader => 'ACCOUNT';

  @override
  String get darkModeSub =>
      'High-contrast light mode is recommended on bright snow';

  @override
  String get switchCamp => 'Switch Camp';

  @override
  String get changeCamp => 'Switch Camp';

  @override
  String get resetDemoData => 'Reset Demo Data';

  @override
  String get campStartDate => 'Start date';

  @override
  String get campEndDate => 'End date';

  @override
  String campSkiDaysSummary(int count, String first, String last) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ski days ($first → $last)',
      one: '1 ski day ($first)',
    );
    return '$_temp0';
  }

  @override
  String get weekdayMon => 'Mon';

  @override
  String get weekdayTue => 'Tue';

  @override
  String get weekdayWed => 'Wed';

  @override
  String get weekdayThu => 'Thu';

  @override
  String get weekdayFri => 'Fri';

  @override
  String get weekdaySat => 'Sat';

  @override
  String get weekdaySun => 'Sun';

  @override
  String get reportDayTotal => 'day total';

  @override
  String get reportGuestsHeader =>
      'Guests / transferred students (on my card):';

  @override
  String get reportPaidDirectly => 'paid directly';

  @override
  String get gpxActivityAlpineSki => 'Alpine Ski (Strava)';

  @override
  String get gpxActivitySnowboard => 'Snowboard (Strava)';

  @override
  String get gpxActivityBackcountrySki => 'Backcountry Ski (Strava)';

  @override
  String get gpxActivityWalk => 'Walk / Test';

  @override
  String get gpxActivityRun => 'Run / Test';

  @override
  String get gpxActivityRide => 'Ride / Test';

  @override
  String gpxTrimReasonStationaryEnd(int minutes) {
    return 'Suggested trimming ~$minutes min of stationary time at the end.';
  }

  @override
  String gpxTrimReasonStationaryStart(int minutes) {
    return 'Suggested trimming ~$minutes min of stationary time at the start.';
  }

  @override
  String gpxTrimReasonStationaryBoth(int startMinutes, int endMinutes) {
    return 'Suggested trimming stationary time (~$startMinutes min start, ~$endMinutes min end).';
  }

  @override
  String gpxTrimReasonLeftPoiana(int minutes) {
    return 'Track left Poiana Brașov — suggested trimming the segment after leaving the resort (~$minutes min).';
  }

  @override
  String gpxTrimReasonStartAndLeftPoiana(int startMinutes) {
    return 'Suggested trimming start idle time (~$startMinutes min) and segment after leaving Poiana Brașov.';
  }

  @override
  String get alertWaTitleLost => '⚠️ LOST PARTICIPANT';

  @override
  String get alertWaTitleEmergency => '🚨 EMERGENCY / INJURY';

  @override
  String get alertWaTitleLowPoints => '💳 OUT OF CARD POINTS';

  @override
  String get alertWaTitleMeetup => '📍 ON-SLOPE MEETUP';

  @override
  String get alertWaInstructorLabel => 'Instructor';

  @override
  String get alertWaParticipantLabel => 'Participant';

  @override
  String get alertWaGroupWord => 'Group';

  @override
  String get alertWaDetailsLabel => 'Details';

  @override
  String get alertWaLocationLabel => 'Location';

  @override
  String get deleteLiftTooltip => 'Delete lift';

  @override
  String get confirmDeleteLiftTitle => 'Confirm lift deletion';

  @override
  String confirmDeleteLiftBody(
    String liftName,
    String valueLabel,
    String personName,
  ) {
    return 'Are you sure you want to delete \"$liftName\" ($valueLabel) for $personName?';
  }

  @override
  String get removeBtn => 'Remove';

  @override
  String studentRemovedFromGroupSnack(String name) {
    return '$name removed from group (Unassigned).';
  }

  @override
  String editLiftPointsTitle(String liftName) {
    return 'Edit points · $liftName';
  }

  @override
  String get editLiftPointsHelp =>
      'Use when lift point tariffs change mid-season by weekday or conditions.';

  @override
  String get editLiftPointsGlobalToggle =>
      'Update globally for all Poiana Brașov camps & verify for today';

  @override
  String confirmPointsBtn(int points, String unit) {
    return 'Confirm $points $unit';
  }

  @override
  String get step1Of2Label => 'Step 1 of 2';

  @override
  String get enterLiftAndCostError => 'Please enter lift name and RON cost.';

  @override
  String get liftUnverifiedTodayHint => 'Unverified today · tap points';

  @override
  String get myGroupLabel => 'My group';

  @override
  String get clearAll => 'Clear all';

  @override
  String get selectAll => 'Select all';

  @override
  String get guestStudentTitle => 'Guest Student';

  @override
  String guestSelectedCount(int count) {
    return '$count selected (one-off)';
  }

  @override
  String get done => 'Done';

  @override
  String get noOtherGroupParticipants =>
      'No matching participants from other groups.';

  @override
  String get groupLabel => 'Group';

  @override
  String get unassigned => 'Unassigned';

  @override
  String get groupPhotoUpdatedSnack => 'Group photo updated ✓';

  @override
  String get studentParentPhoneLabel => 'Student / parent phone';

  @override
  String get skipPhoneCheckboxLabel => 'No phone / I will add it later';

  @override
  String get noStudentMatchHint =>
      'No match in the existing list. Tap the button above to add a new student.';

  @override
  String get currentGroupLabel => 'Current group';

  @override
  String get noPhone => 'No phone';

  @override
  String get phoneWord => 'Phone';

  @override
  String get missingPhonePromptBody =>
      'Phone number is missing. Add it for slope emergencies or tick the skip option below.';

  @override
  String get addToGroupBtn => 'Add to group';

  @override
  String get addBtn => 'Add';

  @override
  String get newCampStudentTitle => 'New Camp Student';

  @override
  String addedByInstructorNotice(String badge) {
    return 'This student will be flagged \"$badge\" so reception spots them in settlement.';
  }

  @override
  String get todayTotalLabel => 'Today';

  @override
  String liftSavedForCountSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lift saved for $count people',
      one: 'Lift saved for 1 person',
    );
    return '$_temp0';
  }

  @override
  String get undoBtn => 'Undo';

  @override
  String get liftUndoneSnack => 'Lift undone.';

  @override
  String get addLiftFabLabel => 'Add Lift';

  @override
  String get reportBtnShort => 'Report';

  @override
  String studentsInGroupCount(int count) {
    return '$count students in group';
  }

  @override
  String get noGroupYetTitle => 'You don\'t have a ski group in this camp yet.';

  @override
  String groupStudentsHeader(int count) {
    return 'Group Students ($count)';
  }

  @override
  String get addStudentShortBtn => 'Student';

  @override
  String get noStudentsInGroupHint =>
      'No students in your group yet. Tap \"Student\" to add.';

  @override
  String guestsTransferredTodayHeader(int count) {
    return 'Guests / transferred lifts today ($count)';
  }

  @override
  String get campCodeExpiredShort => 'This camp code has expired.';

  @override
  String get campStatusBadgeLocked => 'LOCKED';

  @override
  String get campStatusBadgeArchived => 'ARCHIVED';

  @override
  String get campStatusBadgeLive => 'LIVE';

  @override
  String get campStatusBadgeUpcoming => 'UPCOMING';

  @override
  String get campStatusBadgePast => 'PAST';

  @override
  String get fabFromExcel => 'From Excel (.xlsx)';

  @override
  String get fabCreateManual => 'Create manually';

  @override
  String get emptyCampsAdminHint =>
      'Tap the + button below to import camps from Excel (.xlsx) or create one manually.';

  @override
  String campsShownCount(int count) {
    return '$count camps shown';
  }

  @override
  String pastCampsChip(String prefix, int count) {
    return '${prefix}Past ($count)';
  }

  @override
  String pendingInstructorsBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instructors awaiting approval',
      one: '1 instructor awaiting approval',
    );
    return '$_temp0';
  }

  @override
  String get noActiveOrUpcomingCamps =>
      'No active or upcoming camps right now.';

  @override
  String showPastCampsBtn(int count) {
    return 'Show past camps ($count)';
  }

  @override
  String get roleManagerBadge => 'MANAGER';

  @override
  String get roleAdminBadge => 'ADMIN';

  @override
  String get roleInstructorBadge => 'INSTRUCTOR';

  @override
  String campPendingCountBadge(int count) {
    return '$count pending';
  }

  @override
  String codeCopiedSnack(String code) {
    return 'Code copied: $code';
  }

  @override
  String get campActiveCheckBadge => 'Active ✓';

  @override
  String get campTypeAdultSki => 'Adult Ski';

  @override
  String get campTypeSnowboard => 'Snowboard';

  @override
  String get campTypeAdultMixed => 'Ski & Snowboard';

  @override
  String get campTypeAdolescents => 'Adolescents';

  @override
  String get campTypeKids => 'Kids Camp (A + C)';

  @override
  String get campTypeSkiTouring => 'Ski Touring (Multi-resort)';

  @override
  String get campTypeSkiTouringShort => 'Ski Touring';

  @override
  String get importExcelTitle => 'Import Camps from Excel (.xlsx)';

  @override
  String get importExcelDescription =>
      'Files are parsed locally and saved directly to Firestore with you automatically set as Camp Manager and an expiring invite code.';

  @override
  String get importExcelShift2027 => 'Automatically shift dates to 2027';

  @override
  String get importExcelEmptyCamp =>
      'Empty camp (students, deposits, cards — skip old points)';

  @override
  String get importExcelChooseFiles => 'Choose .xlsx files (multi-select)';

  @override
  String importExcelChangeFiles(int count) {
    return 'Change files ($count selected)';
  }

  @override
  String importExcelSummaryCounts(int students, int cards, int lifts) {
    return '$students students · $cards cards · $lifts lifts';
  }

  @override
  String importExcelCodeExpires(String code, String date) {
    return 'Code: $code (expires $date)';
  }

  @override
  String importExcelSuccessSnack(int count) {
    return 'Imported $count camps into Firestore ✓';
  }

  @override
  String importCountBtn(int count) {
    return 'Import ($count)';
  }

  @override
  String get createNewCampTitle => 'Create New Camp';

  @override
  String campCreatedSnack(String code) {
    return 'Camp created ✓ Code: $code';
  }

  @override
  String get createCampBtn => 'Create Camp';

  @override
  String get campNameHintLabel => 'Camp name (e.g. Ski Touring - 2027)';

  @override
  String get campTypeLabel => 'Camp type';

  @override
  String get instructorInviteCodeLabel => 'Instructor invite code';

  @override
  String get campManagersSheetTitle => 'Camp Managers (Co-leads)';

  @override
  String get campManagersSheetSubtitle =>
      'Any active colleague selected here gets camp-level management rights strictly for this camp.';

  @override
  String get enrolledInstructorsSheetTitle => 'Enrolled Camp Instructors';

  @override
  String get editCampTitle => 'Edit Camp';

  @override
  String get campUpdatedSnack => 'Camp updated ✓';

  @override
  String get campNameLabel => 'Camp name';

  @override
  String get campStatusLabel => 'Camp status';

  @override
  String get campStatusOptionActive => 'Active';

  @override
  String get campStatusOptionLocked => 'Locked (read-only)';

  @override
  String get campStatusOptionArchived => 'Archived (past)';

  @override
  String get deleteCampDialogTitle => 'Delete camp permanently?';

  @override
  String deleteCampDialogBody(String campName) {
    return 'Are you sure you want to permanently delete \"$campName\" and all its students, groups, and lift events?';
  }

  @override
  String get deleteCampBtn => 'Delete camp';

  @override
  String get campNotFound => 'Camp not found.';

  @override
  String get editCampTooltip => 'Edit camp';

  @override
  String get bentoStudentsLabel => 'Students';

  @override
  String get bentoGroupsLabel => 'Groups';

  @override
  String get bentoCardsLabel => 'Cards';

  @override
  String get activeCampGoToGroupBtn => 'Active camp ✓ · Go to My Group';

  @override
  String get openInMyGroupBtn => 'Open in My Group';

  @override
  String campPendingInstructorsTitle(int count) {
    return 'Pending Instructors ($count)';
  }

  @override
  String get campPendingInstructorsSubtitle =>
      'Entered this camp code and are waiting for your approval.';

  @override
  String get infoAndScheduleTitle => 'Info & Schedule';

  @override
  String get inviteCodeLabel => 'Invite code';

  @override
  String groupsSectionHeader(int count) {
    return 'Groups ($count)';
  }

  @override
  String get noGroupsCreatedYet => 'No ski groups created in this camp yet.';

  @override
  String get studentsCountWord => 'students';

  @override
  String get noStudentsAssignedYet => 'No students assigned yet.';

  @override
  String unassignedParticipantsHeader(int count) {
    return 'Unassigned participants ($count)';
  }

  @override
  String instructorsSectionHeader(int count) {
    return 'Instructors ($count)';
  }

  @override
  String managersCountBtn(int count) {
    return 'Managers ($count)';
  }

  @override
  String enrolledCountBtn(int count) {
    return 'Enrolled ($count)';
  }

  @override
  String instructorsEnrolledSummary(int count) {
    return '$count instructors enrolled in app.';
  }

  @override
  String get appEnrolledLabel => 'App enrolled';

  @override
  String get editProfileTitle => 'Edit Profile Details';

  @override
  String get editProfilePhoneNote =>
      'Your phone number can also be used to sign in to the app.';

  @override
  String get profileUpdatedSnack => 'Profile updated ✓';

  @override
  String get biometricEnableReason =>
      'Verify Fingerprint or Face ID to enable quick biometric unlock';

  @override
  String get biometricEnabledSnack => 'Fingerprint / Face ID enabled ✓';

  @override
  String get biometricEnableFailedSnack =>
      'Activation cancelled or biometric sensor unavailable.';

  @override
  String get biometricDisabledSnack => 'Fingerprint / Face ID disabled.';

  @override
  String manageUsersSheetTitle(int count) {
    return 'Instructors & Account Approvals ($count)';
  }

  @override
  String get manageUsersManagerSubtitle =>
      'As Camp Manager you can approve or reject requests for your camps.';

  @override
  String get approveBtn => 'Approve';

  @override
  String get deactivateAccountTitle => 'Deactivate account?';

  @override
  String deactivateAccountBody(String name) {
    return '$name will lose access to camps until reactivated.';
  }

  @override
  String get deactivateBtn => 'Deactivate';

  @override
  String get roleOptionInstructor => 'Role: Instructor';

  @override
  String get roleOptionCampManager => 'Role: Camp Manager';

  @override
  String get roleOptionAdmin => 'Role: Admin';

  @override
  String get deactivateAccountMenu => 'Deactivate account';

  @override
  String get profilePhotoUpdatedSnack => 'Profile photo updated ✓';

  @override
  String get editNameAndPhoneTooltip => 'Edit name & phone';

  @override
  String get biometricSettingTitle => 'Fingerprint / Face ID';

  @override
  String get biometricSubActive =>
      'Active · Quick unlock on launch or manual lock';

  @override
  String get biometricSubSupported =>
      'Unlock the app quickly with Fingerprint or Face ID (works offline)';

  @override
  String get biometricSubUnsupported => 'Unavailable on this device or browser';

  @override
  String get adminSectionTitle => 'Firebase Admin (v2)';

  @override
  String get managerSectionTitle => 'Camp Manager (v2)';

  @override
  String get importExcelTileTitle => 'Import camps from Excel (.xlsx)';

  @override
  String get importExcelTileSubtitle =>
      'Upload one or more .xlsx files for 2027 directly to Firestore';

  @override
  String get adminUsersTileTitle => 'Instructors, Roles & Approvals';

  @override
  String get managerUsersTileTitle => 'Approve New Instructors';

  @override
  String get adminUsersTileSubtitle =>
      'Approve accounts, assign Camp Managers, or revoke access';

  @override
  String get managerUsersTileSubtitle => 'Approve pending instructor accounts';

  @override
  String get lockBiometricTileTitle => 'Lock (Fingerprint / Face ID)';

  @override
  String get lockBiometricTileSubtitle =>
      'Keeps 1-tap biometric unlock on Login screen';

  @override
  String get fullSignOut => 'Full Sign Out';

  @override
  String get gpxRecoveredTrackTitle => 'Recovered GPX Track';

  @override
  String get gpxTrimSaveTitle => 'Trim & Save GPX (Strava)';

  @override
  String get discardGpxDialogTitle => 'Discard GPX track?';

  @override
  String get discardGpxDialogBody =>
      'The GPS points recorded in this session will be permanently deleted.';

  @override
  String get discardGpxConfirmBtn => 'Discard';

  @override
  String get gpxLegendKept => 'Kept';

  @override
  String get gpxLegendTrimmed => 'Trimmed';

  @override
  String get gpxApplySuggestionBtn => 'Apply suggestion';

  @override
  String get gpxFullTrackBtn => 'Full track';

  @override
  String get gpxTrackTitleLabel => 'Track title (Strava)';

  @override
  String get gpxActivityTypeLabel => 'Strava activity type';

  @override
  String get gpxSaveAndShareBtn => 'Save & Share .gpx (Strava)';

  @override
  String get gpxDownloadBtn => 'Download .gpx';

  @override
  String get gpxSaveOnlyBtn => 'Save only';

  @override
  String get gpxDiscardBtn => 'Discard track';

  @override
  String get gpxSpeedLabel => 'Speed';

  @override
  String get timeNowShort => 'now';

  @override
  String gpxDownloadedSnack(String fileName) {
    return 'Downloaded: $fileName (ready for Strava upload).';
  }

  @override
  String gpxSavedSnack(String distanceKm, int dropM) {
    return 'GPX saved: $distanceKm km · ${dropM}m↓';
  }

  @override
  String get gpsErrServiceDisabledTitle => 'Location services off';

  @override
  String get gpsErrServiceDisabledSub =>
      'Enable device Location Services (GPS) to record your track.';

  @override
  String get gpsErrSignalUnavailableTitle => 'GPS signal unavailable';

  @override
  String get gpsErrSignalUnavailableSub =>
      'Could not get a GPS fix yet. Try outdoors or near a window and check that Location is enabled.';

  @override
  String get gpsErrPermissionDeniedTitle => 'Location permission needed';

  @override
  String get gpsErrPermissionDeniedSub =>
      'Allow location access so we can record your real GPX track.';

  @override
  String get gpsErrPermissionBlockedTitle => 'Location access blocked';

  @override
  String get gpsErrPermissionBlockedSub =>
      'Location access was previously blocked for this app / site.';

  @override
  String get gpsPwaStepsIos =>
      '1. Open Settings → Privacy & Security → Location Services → Safari Websites → While Using.\n2. Return to PdF Points and tap \"Retry GPS\".';

  @override
  String get gpsPwaStepsAndroid =>
      '1. Long-press the PdF Points app icon (or tap the icon next to the URL bar in Chrome) → App info / Site settings → Permissions → Location → Allow.\n2. Return here and tap \"Retry GPS\".';

  @override
  String get gpsPwaHowToHeader =>
      'How to enable in PWA (browsers block opening OS Settings directly):';

  @override
  String get openSettingsBtn => 'Open Settings';

  @override
  String get retryGpsBtn => 'Retry GPS';

  @override
  String get testDemoTrackBtn => 'Test with simulated Demo track';

  @override
  String get realGpsStartedSnack =>
      'Real GPS started — track auto-saves locally on every point.';

  @override
  String get trackTooShortSnack =>
      'Track too short (minimum 2 GPS points). Move a few meters and try again.';

  @override
  String get lastLiftLabel => 'Last lift';

  @override
  String get centerMapBtn => 'Center';

  @override
  String get callBtn => 'Call';

  @override
  String get alertPinAddedSnack => 'Alert pin added to the map.';

  @override
  String get alertsCoordinationTitle => 'Alerts & Coordination';

  @override
  String get showOnMapTooltip => 'Show on map';

  @override
  String get dropPinAndWhatsAppHeader => 'Drop map pin + WhatsApp message';

  @override
  String get alertLostSub => 'Pick student from group + share pin on WhatsApp';

  @override
  String get alertEmergencySub =>
      'Pick participant + GPS coordinates for fast help';

  @override
  String get alertMeetupSub =>
      'Meetup pin for instructors (e.g. lunch / regroup)';

  @override
  String get alertLowPointsSub => 'Let nearby instructors know you need points';

  @override
  String get searchBoostActiveTitle => 'Search Boost active (30s)';

  @override
  String get searchBoostEnableTitle => 'Enable Search Boost (20 min · 30s)';

  @override
  String get searchBoostSubtitle =>
      'Updates pin faster; auto-reverts to 3 min.';

  @override
  String get stopBtn => 'Stop';

  @override
  String get startBtn => 'Start';

  @override
  String get searchStudentGroupFirstHint =>
      'Search student (your group first)...';

  @override
  String myGroupNamedHeader(String groupName) {
    return 'My group ($groupName)';
  }

  @override
  String get otherCampParticipantsHeader => 'Other camp participants';

  @override
  String get shortDetailsOptionalLabel => 'Short details (optional)';

  @override
  String get pinOnlyBtn => 'Pin only';

  @override
  String get pinAndWhatsAppBtn => 'Pin + WhatsApp';

  @override
  String get aStudentFallback => 'a student';

  @override
  String alertDefaultLost(String who) {
    return 'Looking for $who — anyone nearby on the slope?';
  }

  @override
  String alertDefaultEmergency(String who) {
    return 'Emergency / injury ($who) — need help at the pinned location!';
  }

  @override
  String get alertDefaultMeetup => 'Meet at the pinned location!';

  @override
  String get alertDefaultLowPoints =>
      'Out of card points — anyone near the lift gates?';

  @override
  String get noGpxTracksSavedYet =>
      'No GPX tracks saved yet. Tap \"Rec GPX\" on the map to record a run.';

  @override
  String get showOnMapBtn => 'Show on map';

  @override
  String mapStatusSolo(int count) {
    return 'Solo Mode · $count GPX tracks';
  }

  @override
  String get mapStatusSearchBoost => 'Search Boost · 30s';

  @override
  String get mapStatusPinLive => 'Pin live · 3 min';

  @override
  String mapStatusPoianaInstructors(int count) {
    return 'Poiana · $count instructors';
  }

  @override
  String get pwaKeepScreenAwakeBanner =>
      'PWA: keep screen awake · auto-saving locally';

  @override
  String recoveredGpxBanner(int count) {
    return 'Recovered GPX ($count pts)';
  }

  @override
  String get trimAndSaveBtn => 'Trim & Save';

  @override
  String get openSnowMapPistesTooltip => 'OpenSnowMap Pistes';

  @override
  String get myLocationGpsTooltip => 'My location (GPS)';

  @override
  String get stopGpxBtn => 'Stop GPX';

  @override
  String get recGpxBtn => 'Rec GPX';

  @override
  String get pin3mBtn => 'Pin 3m';

  @override
  String get pinLocationBtn => 'Pin';

  @override
  String get manageUsersPageTitle => 'Instructors & Approvals';

  @override
  String get manageUsersSearchHint => 'Search by name, email or phone...';

  @override
  String manageUsersTabPending(int count) {
    return 'Pending ($count)';
  }

  @override
  String manageUsersTabActive(int count) {
    return 'Active ($count)';
  }

  @override
  String manageUsersTabBlocked(int count) {
    return 'Blocked ($count)';
  }

  @override
  String get manageUsersEmptyPending =>
      'No pending instructor approval requests right now.';

  @override
  String get manageUsersEmptyActive => 'No active accounts found.';

  @override
  String get manageUsersEmptyBlocked => 'No blocked accounts.';

  @override
  String get manageUsersNoSearchResults => 'No accounts match your search.';

  @override
  String get blockedBadge => 'BLOCKED';

  @override
  String get blockAccountMenu => 'Block account';

  @override
  String get unblockAccountBtn => 'Unblock';

  @override
  String get deleteProfileBtn => 'Delete';

  @override
  String get unblockDialogTitle => 'Unblock account?';

  @override
  String unblockDialogBody(String name, String email) {
    return '$name ($email) will be unblocked and returned to unverified status so they can enter a camp invite code again.';
  }

  @override
  String get unblockConfirmBtn => 'Unblock';

  @override
  String accountUnblockedSnack(String name) {
    return '$name has been unblocked ✓';
  }

  @override
  String get deleteBlockedDialogTitle => 'Delete blocked profile?';

  @override
  String deleteBlockedDialogBody(String name, String email) {
    return 'This deletes $name ($email) from the app database (Firestore) and frees their phone number.\n\nNote: Firebase Auth email/password credentials remain until deleted from Firebase Console or Web Admin.';
  }

  @override
  String get deleteBlockedConfirmBtn => 'Delete profile';

  @override
  String profileDeletedSnack(String name) {
    return '$name profile deleted.';
  }

  @override
  String get directJoinToggleTitle => 'Direct instructor enrollment';

  @override
  String get directJoinToggleSubtitle =>
      'Instructors with this camp code join immediately without manual approval. Changes can be undone per instructor in Web Admin.';

  @override
  String get directJoinActiveBadge => 'Direct join';

  @override
  String pendingDirectEnrolledSnack(String campName) {
    return 'Account activated & enrolled in $campName ✓';
  }

  @override
  String get pendingShortBlockBtn => 'Block';

  @override
  String get retry => 'Retry';

  @override
  String get refresh => 'Refresh';

  @override
  String manageUsersTabDeactivated(int count) {
    return 'Deactivated ($count)';
  }

  @override
  String get manageUsersEmptyDeactivated => 'No deactivated accounts.';

  @override
  String get deactivatedBadge => 'DEACTIVATED';

  @override
  String get reactivateAccountBtn => 'Reactivate';

  @override
  String get reactivateDialogTitle => 'Reactivate account?';

  @override
  String reactivateDialogBody(String name, String email) {
    return '$name ($email) will regain access to the app and their enrolled camps.';
  }

  @override
  String get reactivateConfirmBtn => 'Reactivate';

  @override
  String accountReactivatedSnack(String name) {
    return '$name has been reactivated ✓';
  }

  @override
  String accountDeactivatedSnack(String name) {
    return '$name has been deactivated.';
  }

  @override
  String get pendingDeactivatedTitle => 'Account deactivated';

  @override
  String get pendingDeactivatedHeadline =>
      'Your account is temporarily deactivated';

  @override
  String get pendingDeactivatedBody =>
      'Your access to PdF Points has been suspended by an administrator. Contact an administrator to reactivate your account.';

  @override
  String get accountStatusDeactivatedTitle => 'Deactivated account';

  @override
  String accountStatusDeactivatedBody(String name) {
    return '$name currently has a deactivated account and cannot access the app.\n\nAn Admin can reactivate it from Settings → Instructors & Approvals → Deactivated tab.';
  }

  @override
  String accountStatusDeactivatedBodyBy(String name, String by) {
    return '$name currently has a deactivated account (deactivated by $by) and cannot access the app.\n\nAn Admin can reactivate it from Settings → Instructors & Approvals → Deactivated tab.';
  }

  @override
  String get accountStatusBlockedTitle => 'Blocked account';

  @override
  String accountStatusBlockedBody(String name) {
    return '$name\'s account is blocked and restricted from using the instructor app.\n\nAn Admin can unblock or delete the profile from Settings → Instructors & Approvals → Blocked tab.';
  }

  @override
  String get accountStatusTooltipDeactivated =>
      'Account deactivated — tap for info';

  @override
  String get accountStatusTooltipBlocked => 'Account blocked — tap for info';

  @override
  String get closeBtn => 'Close';

  @override
  String get showCodeTooltip => 'Show code';

  @override
  String get hideCodeTooltip => 'Hide code';

  @override
  String get codeCopiedHiddenSnack => 'Invite code copied to clipboard ✓';

  @override
  String get campCreatedHiddenSnack => 'Camp created ✓';

  @override
  String get inviteCodeErrEmpty => 'Enter an invite code.';

  @override
  String get inviteCodeErrLength => 'Code must be between 3 and 32 characters.';

  @override
  String get inviteCodeErrChars =>
      'Use only letters (a-z), digits, \'-\' or \'_\' (no spaces, accents, or \'/\').';

  @override
  String get inviteCodeHelperHint =>
      '3–32 chars: letters, digits, \'-\' or \'_\' (no spaces)';

  @override
  String get lockCampToggleTitle => 'Lock camp (read-only)';

  @override
  String get lockCampToggleSubtitle =>
      'Instructors can no longer add or edit lifts and participants in this camp.';

  @override
  String get settingsSlopeHeader => 'SLOPE & TARIFFS';

  @override
  String get liftPointsSettingsTitle => 'Lift points (today)';

  @override
  String liftPointsConfirmedProgress(int confirmed, int total) {
    return '$confirmed/$total confirmed today';
  }

  @override
  String get liftPointsScreenTitle => 'Lift Points';

  @override
  String get liftPointsScreenSubtitle =>
      'Confirm or adjust today\'s points for Poiana Brașov lifts. Changes sync live for all instructors.';

  @override
  String get liftUnverifiedTodayBadge => 'Unverified today';

  @override
  String liftConfirmedByLabel(String name) {
    return 'Confirmed by $name';
  }

  @override
  String get liftConfirmedTodayLabel => 'Confirmed today';

  @override
  String liftUsedTodayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lifts today',
      one: '1 lift today',
    );
    return '$_temp0';
  }

  @override
  String get confirmBtn => 'Confirm';

  @override
  String confirmAllUnverifiedBtn(int count) {
    return 'Confirm all unverified ($count)';
  }

  @override
  String allLiftsConfirmedTodayBanner(int total) {
    return 'All $total lifts are confirmed for today';
  }

  @override
  String liftPointConfirmedSnack(String liftName, int points, String unit) {
    return '$liftName confirmed at $points $unit';
  }

  @override
  String liftPointUpdatedWithEventsSnack(
    String liftName,
    int points,
    String unit,
    int count,
  ) {
    return '$liftName → $points $unit (updated $count lifts from today)';
  }

  @override
  String allLiftsConfirmedSnack(int count) {
    return 'Confirmed $count lifts for today';
  }

  @override
  String get resetLiftPointsDefaultsMenu => 'Reset to default values';

  @override
  String get resetLiftPointsDialogTitle => 'Reset lift points to defaults?';

  @override
  String get resetLiftPointsDialogBody =>
      'All Poiana Brașov lifts will be reset to standard tariffs and marked confirmed for today.';

  @override
  String resetLiftPointsDialogWithEventsBody(int count, String campName) {
    return 'All lifts will be reset to standard tariffs. There are $count lifts today in \"$campName\" with different points — update them as well?';
  }

  @override
  String get resetBtn => 'Reset';

  @override
  String get resetOnlyFutureBtn => 'Future lifts only';

  @override
  String get resetAndUpdateTodayBtn => 'Reset & update today';

  @override
  String get liftPointsResetSnack => 'Lift points reset to default values';

  @override
  String liftPointsResetWithEventsSnack(int count) {
    return 'Points reset and $count lifts from today updated';
  }

  @override
  String get retroactiveUpdateTitle => 'Update today\'s lifts too?';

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
      other: 'are already $count lifts recorded',
      one: 'is already 1 lift recorded',
    );
    return 'There $_temp0 today for $liftName in \"$campName\".\n\nUpdate their points from $oldPoints to $newPoints $unit as well?';
  }

  @override
  String get retroactiveOnlyFutureBtn => 'Future lifts only';

  @override
  String retroactiveUpdateBothBtn(int count) {
    return 'Update today too ($count)';
  }

  @override
  String skiDayShortLabel(int number) {
    return 'D$number';
  }

  @override
  String totalForDayLabel(int number) {
    return 'Total D$number';
  }

  @override
  String get offlineMapSettingsTitle => 'Offline Poiana Brașov map';

  @override
  String get offlineMapSheetTitle => 'Offline Poiana Brașov Map';

  @override
  String get offlineMapNotDownloadedShort => 'Download map & pistes (~15 MB)';

  @override
  String offlineMapCachedShort(String mb, int tiles) {
    return 'Saved offline · $mb MB ($tiles tiles)';
  }

  @override
  String get offlineMapEmptyStatus => 'Offline map not downloaded yet';

  @override
  String offlineMapReadyStatus(String mb, int tiles) {
    return 'Saved offline · $mb MB ($tiles tiles)';
  }

  @override
  String offlineMapPartialStatus(int cached, int total, String mb) {
    return 'Partially saved · $cached/$total tiles ($mb MB)';
  }

  @override
  String get offlineMapDescription =>
      'Downloads OpenStreetMap base tiles and OpenSnowMap ski pistes for Poiana Brașov & Postăvarul (zoom 13–16) so the map works with zero signal on the slope.';

  @override
  String offlineMapDownloadingProgress(int completed, int total) {
    return 'Downloading... $completed/$total tiles';
  }

  @override
  String get offlineMapDownloadBtn => 'Download Poiana Brașov map offline';

  @override
  String get offlineMapRedownloadBtn => 'Refresh offline map';

  @override
  String offlineMapClearCacheBtn(String mb) {
    return 'Clear offline cache ($mb MB)';
  }

  @override
  String offlineMapDownloadDoneSnack(String mb) {
    return 'Poiana Brașov map saved offline ($mb MB)';
  }

  @override
  String get offlineMapClearedSnack => 'Offline map cache cleared';

  @override
  String get offlineMapWebUnsupported =>
      'Disk offline tile cache is available in the Android / iOS app.';

  @override
  String get gpxDetectedPistesTitle => 'Detected pistes (Poiana Brașov)';

  @override
  String get gpxMissedLiftSuggestionTitle => 'Unlogged GPX lift detected';

  @override
  String gpxMissedLiftSuggestionBody(String liftName, String time) {
    return 'GPX shows a lift on $liftName at $time not logged manually — add for your group?';
  }

  @override
  String get gpxAddMissedLiftBtn => 'Add for group';

  @override
  String gpxMissedLiftAddedSnack(String liftName, int count) {
    return '$liftName added for $count people in group';
  }

  @override
  String get mapOrientationPostavaruUpTooltip =>
      'Orientation: Postăvarul peak up';

  @override
  String get mapOrientationNorthUpTooltip => 'Orientation: North up';

  @override
  String get mapBaseVectorTooltip => 'Map: 3D Alpine (Vector)';

  @override
  String get mapBaseSatelliteTooltip => 'Map: HD Satellite';

  @override
  String get mapSkiExplorerChip => 'Pistes & Lifts';

  @override
  String get mapSkiExplorerTitle => 'Pistes, Lifts & Landmarks';

  @override
  String get mapExplorerTabPistes => 'Pistes';

  @override
  String get mapExplorerTabLifts => 'Lifts';

  @override
  String get mapExplorerTabLandmarks => 'Landmarks';

  @override
  String get mapPisteDiffBlue => 'Easy (Blue)';

  @override
  String get mapPisteDiffRed => 'Medium (Red)';

  @override
  String get mapPisteDiffBlack => 'Difficult (Black)';

  @override
  String get mapLiftKindCableCar => 'Cable car';

  @override
  String get mapLiftKindGondola => 'Gondola';

  @override
  String get mapLiftKindChair => 'Chairlift';

  @override
  String get mapLiftKindPlatter => 'Ski lift';

  @override
  String get mapLandmarkMeetingPoint => 'Meeting point';

  @override
  String get mapLandmarkParkingHint => 'Meeting point · Minibus parking';

  @override
  String get mapLandmarkRescueHint => 'Meeting point · Mountain rescue';

  @override
  String get mapLandmarkPeakHint => 'Mountain peak · Postăvarul Massif';

  @override
  String get mapClearSelectionTooltip => 'Clear highlight';

  @override
  String get mapStartTopPin => 'Top';

  @override
  String get mapFinishBasePin => 'Base';

  @override
  String get gpxBackDialogTitle => 'Close GPX editor?';

  @override
  String get gpxBackDialogBodyDraft =>
      'This track hasn\'t been saved yet. You can keep it as a draft and finish editing later from \"My GPX Tracks\".';

  @override
  String get gpxBackDialogBodyReTrim =>
      'Your trim changes haven\'t been saved yet.';

  @override
  String get gpxBackContinueBtn => 'Continue editing';

  @override
  String get gpxBackKeepDraftBtn => 'Keep as draft';

  @override
  String get gpxBackDiscardChangesBtn => 'Discard changes';

  @override
  String get gpxKeptAsDraftSnack => 'Kept as draft in My GPX Tracks.';

  @override
  String get gpxHistorySettingsTitle => 'My GPX Tracks';

  @override
  String get gpxHistoryScreenTitle => 'My GPX Tracks';

  @override
  String gpxHistoryDraftsBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unsaved drafts',
      one: '1 unsaved draft',
    );
    return '$_temp0';
  }

  @override
  String gpxHistorySavedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saved tracks',
      one: '1 saved track',
    );
    return '$_temp0';
  }

  @override
  String get gpxHistoryEmptyShort => 'No tracks recorded yet';

  @override
  String gpxHistoryDraftsHeader(int count) {
    return 'Unsaved drafts ($count)';
  }

  @override
  String gpxHistorySavedHeader(int count) {
    return 'Saved tracks ($count)';
  }

  @override
  String gpxHistoryDraftPointsLabel(int count) {
    return '$count pts · unsaved';
  }

  @override
  String get gpxHistorySoloTag => 'Solo';

  @override
  String get gpxHistoryCampTag => 'Camp';

  @override
  String get gpxHistoryReTrimBtn => 'Re-Trim';

  @override
  String get gpxHistoryDeleteTitle => 'Delete GPX track?';

  @override
  String gpxHistoryDeleteBody(String name) {
    return 'Are you sure you want to permanently delete \"$name\"?';
  }

  @override
  String get gpxHistoryDeletedSnack => 'GPX track deleted.';

  @override
  String get gpxDraftDeletedSnack => 'GPX draft deleted.';

  @override
  String get gpxHistoryEmptyTitle => 'No GPX tracks yet';

  @override
  String get gpxHistoryEmptySubtitle =>
      'Tap \"Rec GPX\" in the Map tab to record your runs. Any stopped recording appears here automatically even if you close the modal by mistake.';

  @override
  String get gpxHistoryGoToMapBtn => 'Open Map';

  @override
  String get gpxHistoryColleaguesHint =>
      'Colleagues\' camp tracks can be viewed from the Tracks button on the Map.';

  @override
  String get gpxReTrimTitle => 'Edit & Re-Trim GPX';

  @override
  String get gpxNotifRecordingTitle => 'PdF Points · Recording GPX';

  @override
  String get gpxNotifRecordingBody =>
      'GPS active in background — track auto-saves locally.';

  @override
  String get gpxNotifPinTitle => 'PdF Points · Live location (3 min)';

  @override
  String get gpxNotifPinBody =>
      'Your instructor pin updates periodically for colleagues.';

  @override
  String get gpxNotifChannelName => 'PdF Points GPS & GPX';

  @override
  String get gpsStreamLostNotice =>
      'GPS signal temporarily lost — retrying automatically.';

  @override
  String get gpsStreamStartFailedNotice =>
      'Could not start GPS stream. Check location permissions.';

  @override
  String get gpxBatteryTipBanner =>
      'For uninterrupted GPX: Battery → Unrestricted';

  @override
  String get gpxBatteryFixBtn => 'Settings';

  @override
  String get myGroupNoGroupLiveTitle => 'You don\'t have a group yet';

  @override
  String myGroupCreateForCampSubtitle(String campName) {
    return 'Create your group for the live camp ($campName) to start logging lift points.';
  }

  @override
  String get myGroupCreateMultiLiveSubtitle =>
      'Choose a live camp and create your group to start logging lift points.';

  @override
  String get myGroupNoLiveCampTitle => 'No camp currently live';

  @override
  String myGroupNextCampSubtitle(String campName, String period) {
    return 'Next camp: $campName ($period). Open it from Camps if you want to set up your group ahead of time.';
  }

  @override
  String get myGroupNoUpcomingSubtitle =>
      'Open or join a camp from the Camps tab.';

  @override
  String get myGroupPickLiveTitle => 'Choose your live group';

  @override
  String get myGroupPickLiveSubtitle =>
      'You have active groups in multiple live camps.';

  @override
  String get createGroupChooseCampTitle => 'Which camp is this group for?';

  @override
  String get createGroupChooseCampSubtitle =>
      'Select the live camp for your new ski group.';

  @override
  String get createGroupStepContinue => 'Continue';

  @override
  String get groupActionsMenuTooltip => 'Group options';

  @override
  String get renameGroupAction => 'Rename group';

  @override
  String get deleteGroupAction => 'Delete group';

  @override
  String get renameGroupDialogTitle => 'Rename group';

  @override
  String groupRenamedSnack(String name) {
    return 'Group renamed to \"$name\" ✓';
  }

  @override
  String deleteGroupDialogTitle(String name) {
    return 'Delete group \"$name\"?';
  }

  @override
  String get deleteGroupEmptyBody =>
      'This group has no students. You can immediately undo if you change your mind.';

  @override
  String deleteGroupWithStudentsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count students will become unassigned',
      one: '1 student will become unassigned',
    );
    return '$_temp0 and can be picked up by another instructor. Logged lift points stay intact.';
  }

  @override
  String groupDeletedSnack(String name) {
    return 'Group \"$name\" deleted';
  }

  @override
  String groupRestoredSnack(String name) {
    return 'Group \"$name\" restored ✓';
  }
}
