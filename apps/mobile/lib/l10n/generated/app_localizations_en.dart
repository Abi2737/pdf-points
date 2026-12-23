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
  String get phoneHint => '+40 722 123 456';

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
  String get valPhoneInvalidRo10 => 'RO mobile number must have 10 digits';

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
  String get pendingCampCodeLabel => 'Camp invite code (e.g. adulti-3-2027)';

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
  String get addMissingStudent => '+ Add new student (missing from list)';

  @override
  String get addedByInstructorBadge => 'Added by instructor';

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
}
