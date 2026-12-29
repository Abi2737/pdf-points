import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ro.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ro'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'PdF Points'**
  String get appTitle;

  /// No description provided for @subtitleLogin.
  ///
  /// In en, this message translates to:
  /// **'Offline-first instructor app for ski & snowboard camps'**
  String get subtitleLogin;

  /// No description provided for @instructorsOnlyNotice.
  ///
  /// In en, this message translates to:
  /// **'Exclusively for PdF instructors — camp participants check points in the Participant Portal.'**
  String get instructorsOnlyNotice;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @emailOrPhone.
  ///
  /// In en, this message translates to:
  /// **'Email or Phone'**
  String get emailOrPhone;

  /// No description provided for @emailOrPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'name@example.com or 07xx xxx xxx'**
  String get emailOrPhoneHint;

  /// No description provided for @emailHint.
  ///
  /// In en, this message translates to:
  /// **'name@example.com'**
  String get emailHint;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @firstName.
  ///
  /// In en, this message translates to:
  /// **'First Name'**
  String get firstName;

  /// No description provided for @lastName.
  ///
  /// In en, this message translates to:
  /// **'Last Name'**
  String get lastName;

  /// No description provided for @phoneRequired.
  ///
  /// In en, this message translates to:
  /// **'Phone (required)'**
  String get phoneRequired;

  /// No description provided for @phoneOptional.
  ///
  /// In en, this message translates to:
  /// **'Phone (optional)'**
  String get phoneOptional;

  /// No description provided for @phoneHint.
  ///
  /// In en, this message translates to:
  /// **'+40 722 123 456 / +44...'**
  String get phoneHint;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signIn;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @orDivider.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get orDivider;

  /// No description provided for @register.
  ///
  /// In en, this message translates to:
  /// **'Create Instructor Account'**
  String get register;

  /// No description provided for @switchToRegister.
  ///
  /// In en, this message translates to:
  /// **'No account? Register'**
  String get switchToRegister;

  /// No description provided for @switchToLogin.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get switchToLogin;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @enterDemoMode.
  ///
  /// In en, this message translates to:
  /// **'Try Demo Mode (Offline, no login)'**
  String get enterDemoMode;

  /// No description provided for @demoBanner.
  ///
  /// In en, this message translates to:
  /// **'Offline Demo Mode'**
  String get demoBanner;

  /// No description provided for @authDeletedBanner.
  ///
  /// In en, this message translates to:
  /// **'Your previous verification request was removed. You can sign in again or contact your camp manager.'**
  String get authDeletedBanner;

  /// No description provided for @authBiometricTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Unlock'**
  String get authBiometricTitle;

  /// No description provided for @authWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back, {name}!'**
  String authWelcomeBack(String name);

  /// No description provided for @authBiometricSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use Fingerprint / Face ID to continue as {name}'**
  String authBiometricSubtitle(String name);

  /// No description provided for @authBiometricReason.
  ///
  /// In en, this message translates to:
  /// **'Authenticate to unlock PdF Points'**
  String get authBiometricReason;

  /// No description provided for @authBiometricButton.
  ///
  /// In en, this message translates to:
  /// **'Unlock with Fingerprint / Face ID'**
  String get authBiometricButton;

  /// No description provided for @authBiometricSwitchAccount.
  ///
  /// In en, this message translates to:
  /// **'Switch account / Full sign out'**
  String get authBiometricSwitchAccount;

  /// No description provided for @authErrBiometricFailed.
  ///
  /// In en, this message translates to:
  /// **'Biometric verification was cancelled or failed. Please try again.'**
  String get authErrBiometricFailed;

  /// No description provided for @authErrFirebaseUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Firebase is currently unavailable. Please check your connection and retry.'**
  String get authErrFirebaseUnavailable;

  /// No description provided for @authErrPhoneNotFound.
  ///
  /// In en, this message translates to:
  /// **'No account found for this phone number. Check the number or sign in with email.'**
  String get authErrPhoneNotFound;

  /// No description provided for @authErrPhoneInUse.
  ///
  /// In en, this message translates to:
  /// **'This phone number is already linked to another account.'**
  String get authErrPhoneInUse;

  /// No description provided for @authErrGoogleOnly.
  ///
  /// In en, this message translates to:
  /// **'This account uses Google Sign-In (no password set). Tap \"Continue with Google\" below.'**
  String get authErrGoogleOnly;

  /// No description provided for @authErrUnauthorizedDomain.
  ///
  /// In en, this message translates to:
  /// **'Current domain is not authorized in Firebase Auth. Add \"abi2737.github.io\" in Firebase Console → Authentication → Settings → Authorized domains.'**
  String get authErrUnauthorizedDomain;

  /// No description provided for @authErrGoogleNotEnabled.
  ///
  /// In en, this message translates to:
  /// **'Google Sign-In is not enabled yet in Firebase Console (Authentication → Sign-in method → Google).'**
  String get authErrGoogleNotEnabled;

  /// No description provided for @authErrEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists. Sign in with its password or use another email.'**
  String get authErrEmailInUse;

  /// No description provided for @authErrInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'The email address is not valid.'**
  String get authErrInvalidEmail;

  /// No description provided for @authErrWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Password is too weak. Use at least 6 characters.'**
  String get authErrWeakPassword;

  /// No description provided for @authErrTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a moment and try again.'**
  String get authErrTooManyRequests;

  /// No description provided for @authErrNetwork.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Check your network and try again.'**
  String get authErrNetwork;

  /// No description provided for @authErrPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Firestore permission denied. Make sure the latest rules are published in Firebase Console.'**
  String get authErrPermissionDenied;

  /// No description provided for @authErrInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email/phone or password.'**
  String get authErrInvalidCredentials;

  /// No description provided for @valEnterFirstName.
  ///
  /// In en, this message translates to:
  /// **'Enter first name'**
  String get valEnterFirstName;

  /// No description provided for @valEnterLastName.
  ///
  /// In en, this message translates to:
  /// **'Enter last name'**
  String get valEnterLastName;

  /// No description provided for @valMin2Letters.
  ///
  /// In en, this message translates to:
  /// **'At least 2 letters'**
  String get valMin2Letters;

  /// No description provided for @valLettersOnly.
  ///
  /// In en, this message translates to:
  /// **'Letters only, no digits'**
  String get valLettersOnly;

  /// No description provided for @valPhoneRequired.
  ///
  /// In en, this message translates to:
  /// **'Phone number is required'**
  String get valPhoneRequired;

  /// No description provided for @valPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid phone format (e.g. +40 722 123 456)'**
  String get valPhoneInvalid;

  /// No description provided for @valPhoneInvalidRo40.
  ///
  /// In en, this message translates to:
  /// **'Invalid +40 number (9 digits after +40)'**
  String get valPhoneInvalidRo40;

  /// No description provided for @valPhoneInvalidRo10.
  ///
  /// In en, this message translates to:
  /// **'10 digits for RO (07xx...) or use +country code (e.g. +44...)'**
  String get valPhoneInvalidRo10;

  /// No description provided for @valPhoneTooShort.
  ///
  /// In en, this message translates to:
  /// **'Too short (min. 8 digits)'**
  String get valPhoneTooShort;

  /// No description provided for @valPhoneTooLong.
  ///
  /// In en, this message translates to:
  /// **'Too long (max. 15 digits)'**
  String get valPhoneTooLong;

  /// No description provided for @valEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address'**
  String get valEmailRequired;

  /// No description provided for @valEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid email (e.g. name@domain.com)'**
  String get valEmailInvalid;

  /// No description provided for @valLoginIdRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your email or phone number'**
  String get valLoginIdRequired;

  /// No description provided for @valPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get valPasswordRequired;

  /// No description provided for @valPasswordMin6.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get valPasswordMin6;

  /// No description provided for @pendingVerificationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Instructor Verification'**
  String get pendingVerificationSubtitle;

  /// No description provided for @pendingBadgeWaiting.
  ///
  /// In en, this message translates to:
  /// **'AWAITING APPROVAL'**
  String get pendingBadgeWaiting;

  /// No description provided for @pendingBadgeUnverified.
  ///
  /// In en, this message translates to:
  /// **'UNVERIFIED ACCOUNT'**
  String get pendingBadgeUnverified;

  /// No description provided for @pendingStepAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get pendingStepAccount;

  /// No description provided for @pendingStepCampCode.
  ///
  /// In en, this message translates to:
  /// **'Camp code'**
  String get pendingStepCampCode;

  /// No description provided for @pendingStepApproval.
  ///
  /// In en, this message translates to:
  /// **'Approval'**
  String get pendingStepApproval;

  /// No description provided for @pendingGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hi, {name}!'**
  String pendingGreeting(String name);

  /// No description provided for @pendingGreetingFallback.
  ///
  /// In en, this message translates to:
  /// **'Hi!'**
  String get pendingGreetingFallback;

  /// No description provided for @pendingHeroWaitingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your request is live. As soon as the camp manager approves it, the app unlocks automatically.'**
  String get pendingHeroWaitingSubtitle;

  /// No description provided for @pendingHeroCodeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'To keep camp data private, enter your camp code so the camp manager can approve your account.'**
  String get pendingHeroCodeSubtitle;

  /// No description provided for @pendingStep2Title.
  ///
  /// In en, this message translates to:
  /// **'Step 2 · Camp Code'**
  String get pendingStep2Title;

  /// No description provided for @pendingChangeCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Change camp code'**
  String get pendingChangeCodeTitle;

  /// No description provided for @pendingStep2Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Get the code from the camp WhatsApp group.'**
  String get pendingStep2Subtitle;

  /// No description provided for @pendingCampCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Camp code (e.g. pdf2027)'**
  String get pendingCampCodeLabel;

  /// No description provided for @pendingSubmitRequest.
  ///
  /// In en, this message translates to:
  /// **'Submit Verification Request'**
  String get pendingSubmitRequest;

  /// No description provided for @pendingBackToWaiting.
  ///
  /// In en, this message translates to:
  /// **'Back to waiting status'**
  String get pendingBackToWaiting;

  /// No description provided for @pendingWaitingTitle.
  ///
  /// In en, this message translates to:
  /// **'Request submitted'**
  String get pendingWaitingTitle;

  /// No description provided for @pendingWaitingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting for camp manager approval'**
  String get pendingWaitingSubtitle;

  /// No description provided for @pendingRequestedCampLabel.
  ///
  /// In en, this message translates to:
  /// **'Requested camp'**
  String get pendingRequestedCampLabel;

  /// No description provided for @pendingAutoUnlockNote.
  ///
  /// In en, this message translates to:
  /// **'No need to refresh — once the camp manager or admin approves your account, you will enter the camp automatically.'**
  String get pendingAutoUnlockNote;

  /// No description provided for @pendingWaitingBody.
  ///
  /// In en, this message translates to:
  /// **'Your request for {campName} is visible to the camp manager and admins. Keep this page open or return later — access unlocks automatically.'**
  String pendingWaitingBody(String campName);

  /// No description provided for @pendingChangeCampCode.
  ///
  /// In en, this message translates to:
  /// **'Change camp code'**
  String get pendingChangeCampCode;

  /// No description provided for @pendingDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Details (required for approval)'**
  String get pendingDetailsTitle;

  /// No description provided for @pendingDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Camp managers see your name and phone when reviewing your request.'**
  String get pendingDetailsSubtitle;

  /// No description provided for @pendingSaveDetails.
  ///
  /// In en, this message translates to:
  /// **'Save details'**
  String get pendingSaveDetails;

  /// No description provided for @pendingSavedShort.
  ///
  /// In en, this message translates to:
  /// **'Saved ✓'**
  String get pendingSavedShort;

  /// No description provided for @pendingDetailsSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile details saved ✓'**
  String get pendingDetailsSaved;

  /// No description provided for @pendingRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Verification request sent for {campName} ✓'**
  String pendingRequestSent(String campName);

  /// No description provided for @pendingRejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Request rejected for {campName}'**
  String pendingRejectedTitle(String campName);

  /// No description provided for @pendingRejectedBody.
  ///
  /// In en, this message translates to:
  /// **'Your personal details are still saved below. You can enter another camp code or contact the camp organizer.'**
  String get pendingRejectedBody;

  /// No description provided for @pendingBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Access Restricted'**
  String get pendingBlockedTitle;

  /// No description provided for @pendingBlockedHeadline.
  ///
  /// In en, this message translates to:
  /// **'Instructors-Only App'**
  String get pendingBlockedHeadline;

  /// No description provided for @pendingBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'This account has been blocked by an administrator because PdF Points is reserved exclusively for PdF instructors. If you are a camp participant, please use the Participant Portal. If you think this is a mistake, contact your camp administrator.'**
  String get pendingBlockedBody;

  /// No description provided for @pendingErrIncompleteProfile.
  ///
  /// In en, this message translates to:
  /// **'Please complete your First Name, Last Name, and Phone below first.'**
  String get pendingErrIncompleteProfile;

  /// No description provided for @pendingErrEmptyCode.
  ///
  /// In en, this message translates to:
  /// **'Please enter the camp code received from the organizer.'**
  String get pendingErrEmptyCode;

  /// No description provided for @pendingErrExpiredCode.
  ///
  /// In en, this message translates to:
  /// **'This camp code has expired. Ask the camp manager for an active code.'**
  String get pendingErrExpiredCode;

  /// No description provided for @pendingErrPhoneInUse.
  ///
  /// In en, this message translates to:
  /// **'This phone number is already linked to another account.'**
  String get pendingErrPhoneInUse;

  /// No description provided for @pendingErrInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'Invalid camp code. Please double-check the code received from the organizer.'**
  String get pendingErrInvalidCode;

  /// No description provided for @pendingErrAccountBlocked.
  ///
  /// In en, this message translates to:
  /// **'This account has been blocked by an administrator.'**
  String get pendingErrAccountBlocked;

  /// No description provided for @pendingErrSubmitFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not submit request. Please check the code or your internet connection.'**
  String get pendingErrSubmitFailed;

  /// No description provided for @pendingErrSaveProfileFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save details. Please try again.'**
  String get pendingErrSaveProfileFailed;

  /// No description provided for @openCampNamed.
  ///
  /// In en, this message translates to:
  /// **'Open: {name}'**
  String openCampNamed(String name);

  /// No description provided for @browseCamps.
  ///
  /// In en, this message translates to:
  /// **'Browse Camps'**
  String get browseCamps;

  /// No description provided for @pendingRequestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Activation Requests · {count}'**
  String pendingRequestsTitle(int count);

  /// No description provided for @pendingRequestsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Instructors who entered a camp code and are waiting for approval.'**
  String get pendingRequestsSubtitle;

  /// No description provided for @pendingBadge.
  ///
  /// In en, this message translates to:
  /// **'PENDING'**
  String get pendingBadge;

  /// No description provided for @pendingApproveEnroll.
  ///
  /// In en, this message translates to:
  /// **'Approve & Enroll'**
  String get pendingApproveEnroll;

  /// No description provided for @pendingRejectBtn.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get pendingRejectBtn;

  /// No description provided for @pendingBlockBtn.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get pendingBlockBtn;

  /// No description provided for @pendingApprovedSnack.
  ///
  /// In en, this message translates to:
  /// **'{name} approved and enrolled in camp ✓'**
  String pendingApprovedSnack(String name);

  /// No description provided for @pendingRejectedSnack.
  ///
  /// In en, this message translates to:
  /// **'Request for {name} was rejected.'**
  String pendingRejectedSnack(String name);

  /// No description provided for @pendingBlockedSnack.
  ///
  /// In en, this message translates to:
  /// **'Account {name} has been blocked.'**
  String pendingBlockedSnack(String name);

  /// No description provided for @rejectPendingDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Reject activation request?'**
  String get rejectPendingDialogTitle;

  /// No description provided for @rejectPendingDialogBody.
  ///
  /// In en, this message translates to:
  /// **'The request from {name} ({email}) for {campName} will be rejected. Their account and personal details will be preserved so they can enter another camp code if needed.'**
  String rejectPendingDialogBody(String name, String email, String campName);

  /// No description provided for @rejectPendingConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reject request'**
  String get rejectPendingConfirm;

  /// No description provided for @blockPendingDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Block this account?'**
  String get blockPendingDialogTitle;

  /// No description provided for @blockPendingDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to block {name} ({email})? They will no longer be able to submit camp requests (recommended if a participant created an account by mistake). An admin can unblock or permanently delete it later in Web Admin.'**
  String blockPendingDialogBody(String name, String email);

  /// No description provided for @blockPendingConfirm.
  ///
  /// In en, this message translates to:
  /// **'Block account'**
  String get blockPendingConfirm;

  /// No description provided for @timeJustNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get timeJustNow;

  /// No description provided for @timeMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m ago'**
  String timeMinutesAgo(int minutes);

  /// No description provided for @timeHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{hours}h ago'**
  String timeHoursAgo(int hours);

  /// No description provided for @timeDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{days}d ago'**
  String timeDaysAgo(int days);

  /// No description provided for @selectCamp.
  ///
  /// In en, this message translates to:
  /// **'Select Camp'**
  String get selectCamp;

  /// No description provided for @allCamps.
  ///
  /// In en, this message translates to:
  /// **'All Camps'**
  String get allCamps;

  /// No description provided for @myCamps.
  ///
  /// In en, this message translates to:
  /// **'My Camps'**
  String get myCamps;

  /// No description provided for @joinWithCode.
  ///
  /// In en, this message translates to:
  /// **'Join with Camp Code'**
  String get joinWithCode;

  /// No description provided for @campCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Camp code (e.g. pdfiarna)'**
  String get campCodeHint;

  /// No description provided for @join.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get join;

  /// No description provided for @invalidCampCode.
  ///
  /// In en, this message translates to:
  /// **'Invalid camp code.'**
  String get invalidCampCode;

  /// No description provided for @noCampsYet.
  ///
  /// In en, this message translates to:
  /// **'No camps enrolled yet.'**
  String get noCampsYet;

  /// No description provided for @tabGroup.
  ///
  /// In en, this message translates to:
  /// **'My Group'**
  String get tabGroup;

  /// No description provided for @tabCamps.
  ///
  /// In en, this message translates to:
  /// **'Camps'**
  String get tabCamps;

  /// No description provided for @tabMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get tabMap;

  /// No description provided for @tabMapGpx.
  ///
  /// In en, this message translates to:
  /// **'Map & GPX'**
  String get tabMapGpx;

  /// No description provided for @tabGpx.
  ///
  /// In en, this message translates to:
  /// **'GPX Tracks'**
  String get tabGpx;

  /// No description provided for @tabSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tabSettings;

  /// No description provided for @noActiveCampTitle.
  ///
  /// In en, this message translates to:
  /// **'No active camp selected'**
  String get noActiveCampTitle;

  /// No description provided for @noActiveCampSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Open a camp from the Camps tab to start logging lifts for your group.'**
  String get noActiveCampSubtitle;

  /// No description provided for @openCampsTab.
  ///
  /// In en, this message translates to:
  /// **'Open Camps'**
  String get openCampsTab;

  /// No description provided for @online.
  ///
  /// In en, this message translates to:
  /// **'Online · Synced'**
  String get online;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Offline · Saved locally'**
  String get offline;

  /// No description provided for @campLocked.
  ///
  /// In en, this message translates to:
  /// **'Camp is locked by admin — editing is disabled.'**
  String get campLocked;

  /// No description provided for @myCards.
  ///
  /// In en, this message translates to:
  /// **'My Cards (est. balance)'**
  String get myCards;

  /// No description provided for @lowBalance.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get lowBalance;

  /// No description provided for @addLift.
  ///
  /// In en, this message translates to:
  /// **'Add Lift'**
  String get addLift;

  /// No description provided for @whatsappReport.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp Report'**
  String get whatsappReport;

  /// No description provided for @addStudentToGroup.
  ///
  /// In en, this message translates to:
  /// **'Add Student to Group'**
  String get addStudentToGroup;

  /// No description provided for @searchParticipant.
  ///
  /// In en, this message translates to:
  /// **'Search participant...'**
  String get searchParticipant;

  /// No description provided for @selectLift.
  ///
  /// In en, this message translates to:
  /// **'Select Lift'**
  String get selectLift;

  /// No description provided for @selectParticipants.
  ///
  /// In en, this message translates to:
  /// **'Select Participants'**
  String get selectParticipants;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @liftCatCableCar.
  ///
  /// In en, this message translates to:
  /// **'Cable car'**
  String get liftCatCableCar;

  /// No description provided for @liftCatGondola.
  ///
  /// In en, this message translates to:
  /// **'Gondola'**
  String get liftCatGondola;

  /// No description provided for @liftCatChairlift.
  ///
  /// In en, this message translates to:
  /// **'Chairlift'**
  String get liftCatChairlift;

  /// No description provided for @liftCatSkilift.
  ///
  /// In en, this message translates to:
  /// **'Ski lift'**
  String get liftCatSkilift;

  /// No description provided for @addGuestTitle.
  ///
  /// In en, this message translates to:
  /// **'+ Guest from another group (one-off)'**
  String get addGuestTitle;

  /// No description provided for @cardOverride.
  ///
  /// In en, this message translates to:
  /// **'Card used (optional override)'**
  String get cardOverride;

  /// No description provided for @cardAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic (my A / C card)'**
  String get cardAuto;

  /// No description provided for @pointsPoiana.
  ///
  /// In en, this message translates to:
  /// **'Poiana Points'**
  String get pointsPoiana;

  /// No description provided for @otherResortRon.
  ///
  /// In en, this message translates to:
  /// **'Other Resort (RON)'**
  String get otherResortRon;

  /// No description provided for @locationLabel.
  ///
  /// In en, this message translates to:
  /// **'Location (e.g. Sinaia, Bâlea)'**
  String get locationLabel;

  /// No description provided for @liftNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Lift / Cable car name'**
  String get liftNameLabel;

  /// No description provided for @costRonLabel.
  ///
  /// In en, this message translates to:
  /// **'Cost (RON)'**
  String get costRonLabel;

  /// No description provided for @paidDirectlyLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid directly by participant (0 RON camp settlement)'**
  String get paidDirectlyLabel;

  /// No description provided for @saveLift.
  ///
  /// In en, this message translates to:
  /// **'Save Lift'**
  String get saveLift;

  /// No description provided for @duplicateWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Possible duplicate (< 3 min) for:'**
  String get duplicateWarningTitle;

  /// No description provided for @saveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Save anyway'**
  String get saveAnyway;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard ✓'**
  String get copied;

  /// No description provided for @noLiftsForDay.
  ///
  /// In en, this message translates to:
  /// **'No lifts recorded on this day.'**
  String get noLiftsForDay;

  /// No description provided for @guestBadge.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get guestBadge;

  /// No description provided for @paidDirectBadge.
  ///
  /// In en, this message translates to:
  /// **'Paid direct'**
  String get paidDirectBadge;

  /// No description provided for @ptsUnit.
  ///
  /// In en, this message translates to:
  /// **'pts'**
  String get ptsUnit;

  /// No description provided for @instructorRole.
  ///
  /// In en, this message translates to:
  /// **'Instructor (Adult A Card)'**
  String get instructorRole;

  /// No description provided for @moveFromGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Participant in another group'**
  String get moveFromGroupTitle;

  /// No description provided for @moveFromGroupBody.
  ///
  /// In en, this message translates to:
  /// **'{name} is already in group {oldGroup}. Move them to your group? The previous instructor will receive an in-app notice.'**
  String moveFromGroupBody(String name, String oldGroup);

  /// No description provided for @move.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get move;

  /// No description provided for @removeFromGroup.
  ///
  /// In en, this message translates to:
  /// **'Remove from my group'**
  String get removeFromGroup;

  /// No description provided for @removeFromGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove student from group?'**
  String get removeFromGroupTitle;

  /// No description provided for @removeFromGroupBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to remove {name} from group {groupName}? Recorded points stay saved and the student becomes Unassigned so another instructor can add them.'**
  String removeFromGroupBody(String name, String groupName);

  /// No description provided for @acknowledgeNotice.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get acknowledgeNotice;

  /// No description provided for @transferNoticeText.
  ///
  /// In en, this message translates to:
  /// **'{studentName} was moved to group {toGroup} (by {movedBy}).'**
  String transferNoticeText(String studentName, String toGroup, String movedBy);

  /// No description provided for @createMyGroup.
  ///
  /// In en, this message translates to:
  /// **'Create My Group'**
  String get createMyGroup;

  /// No description provided for @groupNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Group name (e.g. Alex Beginners)'**
  String get groupNameLabel;

  /// No description provided for @groupPhotoLabel.
  ///
  /// In en, this message translates to:
  /// **'Group photo (optional)'**
  String get groupPhotoLabel;

  /// No description provided for @changeGroupPhoto.
  ///
  /// In en, this message translates to:
  /// **'Group photo'**
  String get changeGroupPhoto;

  /// No description provided for @changeProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change profile photo'**
  String get changeProfilePhoto;

  /// No description provided for @addMissingStudent.
  ///
  /// In en, this message translates to:
  /// **'Add new student (missing from list)'**
  String get addMissingStudent;

  /// No description provided for @addMissingStudentCompact.
  ///
  /// In en, this message translates to:
  /// **'Add new student'**
  String get addMissingStudentCompact;

  /// No description provided for @addedByInstructorBadge.
  ///
  /// In en, this message translates to:
  /// **'Added by instructor'**
  String get addedByInstructorBadge;

  /// No description provided for @addedByNamedBadge.
  ///
  /// In en, this message translates to:
  /// **'Added by {name}'**
  String addedByNamedBadge(String name);

  /// No description provided for @editStudentDetails.
  ///
  /// In en, this message translates to:
  /// **'Edit phone / notes'**
  String get editStudentDetails;

  /// No description provided for @commentLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes / level (optional)'**
  String get commentLabel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @sendAlert.
  ///
  /// In en, this message translates to:
  /// **'Send 1-Tap Alert'**
  String get sendAlert;

  /// No description provided for @alertLost.
  ///
  /// In en, this message translates to:
  /// **'Lost participant'**
  String get alertLost;

  /// No description provided for @alertLowPoints.
  ///
  /// In en, this message translates to:
  /// **'Out of card points'**
  String get alertLowPoints;

  /// No description provided for @alertMeetup.
  ///
  /// In en, this message translates to:
  /// **'Meet at my location'**
  String get alertMeetup;

  /// No description provided for @alertEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency / Injury'**
  String get alertEmergency;

  /// No description provided for @alertSent.
  ///
  /// In en, this message translates to:
  /// **'Alert sent to all instructors ✓'**
  String get alertSent;

  /// No description provided for @activeAlerts.
  ///
  /// In en, this message translates to:
  /// **'Active Alerts'**
  String get activeAlerts;

  /// No description provided for @resolve.
  ///
  /// In en, this message translates to:
  /// **'Resolve'**
  String get resolve;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get darkMode;

  /// No description provided for @settingsPreferencesHeader.
  ///
  /// In en, this message translates to:
  /// **'PREFERENCES'**
  String get settingsPreferencesHeader;

  /// No description provided for @settingsAccountHeader.
  ///
  /// In en, this message translates to:
  /// **'ACCOUNT'**
  String get settingsAccountHeader;

  /// No description provided for @darkModeSub.
  ///
  /// In en, this message translates to:
  /// **'High-contrast light mode is recommended on bright snow'**
  String get darkModeSub;

  /// No description provided for @switchCamp.
  ///
  /// In en, this message translates to:
  /// **'Switch Camp'**
  String get switchCamp;

  /// No description provided for @changeCamp.
  ///
  /// In en, this message translates to:
  /// **'Switch Camp'**
  String get changeCamp;

  /// No description provided for @resetDemoData.
  ///
  /// In en, this message translates to:
  /// **'Reset Demo Data'**
  String get resetDemoData;

  /// No description provided for @campStartDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get campStartDate;

  /// No description provided for @campEndDate.
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get campEndDate;

  /// No description provided for @campSkiDaysSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 ski day ({first})} other{{count} ski days ({first} → {last})}}'**
  String campSkiDaysSummary(int count, String first, String last);

  /// No description provided for @weekdayMon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get weekdayMon;

  /// No description provided for @weekdayTue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get weekdayTue;

  /// No description provided for @weekdayWed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get weekdayWed;

  /// No description provided for @weekdayThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get weekdayThu;

  /// No description provided for @weekdayFri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get weekdayFri;

  /// No description provided for @weekdaySat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get weekdaySat;

  /// No description provided for @weekdaySun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get weekdaySun;

  /// No description provided for @reportDayTotal.
  ///
  /// In en, this message translates to:
  /// **'day total'**
  String get reportDayTotal;

  /// No description provided for @reportGuestsHeader.
  ///
  /// In en, this message translates to:
  /// **'Guests / transferred students (on my card):'**
  String get reportGuestsHeader;

  /// No description provided for @reportPaidDirectly.
  ///
  /// In en, this message translates to:
  /// **'paid directly'**
  String get reportPaidDirectly;

  /// No description provided for @gpxActivityAlpineSki.
  ///
  /// In en, this message translates to:
  /// **'Alpine Ski (Strava)'**
  String get gpxActivityAlpineSki;

  /// No description provided for @gpxActivitySnowboard.
  ///
  /// In en, this message translates to:
  /// **'Snowboard (Strava)'**
  String get gpxActivitySnowboard;

  /// No description provided for @gpxActivityBackcountrySki.
  ///
  /// In en, this message translates to:
  /// **'Backcountry Ski (Strava)'**
  String get gpxActivityBackcountrySki;

  /// No description provided for @gpxActivityWalk.
  ///
  /// In en, this message translates to:
  /// **'Walk / Test'**
  String get gpxActivityWalk;

  /// No description provided for @gpxActivityRun.
  ///
  /// In en, this message translates to:
  /// **'Run / Test'**
  String get gpxActivityRun;

  /// No description provided for @gpxActivityRide.
  ///
  /// In en, this message translates to:
  /// **'Ride / Test'**
  String get gpxActivityRide;

  /// No description provided for @gpxTrimReasonStationaryEnd.
  ///
  /// In en, this message translates to:
  /// **'Suggested trimming ~{minutes} min of stationary time at the end.'**
  String gpxTrimReasonStationaryEnd(int minutes);

  /// No description provided for @gpxTrimReasonStationaryStart.
  ///
  /// In en, this message translates to:
  /// **'Suggested trimming ~{minutes} min of stationary time at the start.'**
  String gpxTrimReasonStationaryStart(int minutes);

  /// No description provided for @gpxTrimReasonStationaryBoth.
  ///
  /// In en, this message translates to:
  /// **'Suggested trimming stationary time (~{startMinutes} min start, ~{endMinutes} min end).'**
  String gpxTrimReasonStationaryBoth(int startMinutes, int endMinutes);

  /// No description provided for @gpxTrimReasonLeftPoiana.
  ///
  /// In en, this message translates to:
  /// **'Track left Poiana Brașov — suggested trimming the segment after leaving the resort (~{minutes} min).'**
  String gpxTrimReasonLeftPoiana(int minutes);

  /// No description provided for @gpxTrimReasonStartAndLeftPoiana.
  ///
  /// In en, this message translates to:
  /// **'Suggested trimming start idle time (~{startMinutes} min) and segment after leaving Poiana Brașov.'**
  String gpxTrimReasonStartAndLeftPoiana(int startMinutes);

  /// No description provided for @alertWaTitleLost.
  ///
  /// In en, this message translates to:
  /// **'⚠️ LOST PARTICIPANT'**
  String get alertWaTitleLost;

  /// No description provided for @alertWaTitleEmergency.
  ///
  /// In en, this message translates to:
  /// **'🚨 EMERGENCY / INJURY'**
  String get alertWaTitleEmergency;

  /// No description provided for @alertWaTitleLowPoints.
  ///
  /// In en, this message translates to:
  /// **'💳 OUT OF CARD POINTS'**
  String get alertWaTitleLowPoints;

  /// No description provided for @alertWaTitleMeetup.
  ///
  /// In en, this message translates to:
  /// **'📍 ON-SLOPE MEETUP'**
  String get alertWaTitleMeetup;

  /// No description provided for @alertWaInstructorLabel.
  ///
  /// In en, this message translates to:
  /// **'Instructor'**
  String get alertWaInstructorLabel;

  /// No description provided for @alertWaParticipantLabel.
  ///
  /// In en, this message translates to:
  /// **'Participant'**
  String get alertWaParticipantLabel;

  /// No description provided for @alertWaGroupWord.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get alertWaGroupWord;

  /// No description provided for @alertWaDetailsLabel.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get alertWaDetailsLabel;

  /// No description provided for @alertWaLocationLabel.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get alertWaLocationLabel;

  /// No description provided for @deleteLiftTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete lift'**
  String get deleteLiftTooltip;

  /// No description provided for @confirmDeleteLiftTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm lift deletion'**
  String get confirmDeleteLiftTitle;

  /// No description provided for @confirmDeleteLiftBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{liftName}\" ({valueLabel}) for {personName}?'**
  String confirmDeleteLiftBody(
    String liftName,
    String valueLabel,
    String personName,
  );

  /// No description provided for @removeBtn.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeBtn;

  /// No description provided for @studentRemovedFromGroupSnack.
  ///
  /// In en, this message translates to:
  /// **'{name} removed from group (Unassigned).'**
  String studentRemovedFromGroupSnack(String name);

  /// No description provided for @editLiftPointsTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit points · {liftName}'**
  String editLiftPointsTitle(String liftName);

  /// No description provided for @editLiftPointsHelp.
  ///
  /// In en, this message translates to:
  /// **'Use when lift point tariffs change mid-season by weekday or conditions.'**
  String get editLiftPointsHelp;

  /// No description provided for @editLiftPointsGlobalToggle.
  ///
  /// In en, this message translates to:
  /// **'Update globally for all Poiana Brașov camps & verify for today'**
  String get editLiftPointsGlobalToggle;

  /// No description provided for @confirmPointsBtn.
  ///
  /// In en, this message translates to:
  /// **'Confirm {points} {unit}'**
  String confirmPointsBtn(int points, String unit);

  /// No description provided for @step1Of2Label.
  ///
  /// In en, this message translates to:
  /// **'Step 1 of 2'**
  String get step1Of2Label;

  /// No description provided for @enterLiftAndCostError.
  ///
  /// In en, this message translates to:
  /// **'Please enter lift name and RON cost.'**
  String get enterLiftAndCostError;

  /// No description provided for @liftUnverifiedTodayHint.
  ///
  /// In en, this message translates to:
  /// **'Unverified today · tap points'**
  String get liftUnverifiedTodayHint;

  /// No description provided for @myGroupLabel.
  ///
  /// In en, this message translates to:
  /// **'My group'**
  String get myGroupLabel;

  /// No description provided for @clearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get clearAll;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @guestStudentTitle.
  ///
  /// In en, this message translates to:
  /// **'Guest Student'**
  String get guestStudentTitle;

  /// No description provided for @guestSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected (one-off)'**
  String guestSelectedCount(int count);

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @noOtherGroupParticipants.
  ///
  /// In en, this message translates to:
  /// **'No matching participants from other groups.'**
  String get noOtherGroupParticipants;

  /// No description provided for @groupLabel.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get groupLabel;

  /// No description provided for @unassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get unassigned;

  /// No description provided for @groupPhotoUpdatedSnack.
  ///
  /// In en, this message translates to:
  /// **'Group photo updated ✓'**
  String get groupPhotoUpdatedSnack;

  /// No description provided for @studentParentPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Student / parent phone'**
  String get studentParentPhoneLabel;

  /// No description provided for @skipPhoneCheckboxLabel.
  ///
  /// In en, this message translates to:
  /// **'No phone / I will add it later'**
  String get skipPhoneCheckboxLabel;

  /// No description provided for @noStudentMatchHint.
  ///
  /// In en, this message translates to:
  /// **'No match in the existing list. Tap the button above to add a new student.'**
  String get noStudentMatchHint;

  /// No description provided for @currentGroupLabel.
  ///
  /// In en, this message translates to:
  /// **'Current group'**
  String get currentGroupLabel;

  /// No description provided for @noPhone.
  ///
  /// In en, this message translates to:
  /// **'No phone'**
  String get noPhone;

  /// No description provided for @phoneWord.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phoneWord;

  /// No description provided for @missingPhonePromptBody.
  ///
  /// In en, this message translates to:
  /// **'Phone number is missing. Add it for slope emergencies or tick the skip option below.'**
  String get missingPhonePromptBody;

  /// No description provided for @addToGroupBtn.
  ///
  /// In en, this message translates to:
  /// **'Add to group'**
  String get addToGroupBtn;

  /// No description provided for @addBtn.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addBtn;

  /// No description provided for @newCampStudentTitle.
  ///
  /// In en, this message translates to:
  /// **'New Camp Student'**
  String get newCampStudentTitle;

  /// No description provided for @addedByInstructorNotice.
  ///
  /// In en, this message translates to:
  /// **'This student will be flagged \"{badge}\" so reception spots them in settlement.'**
  String addedByInstructorNotice(String badge);

  /// No description provided for @todayTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayTotalLabel;

  /// No description provided for @liftSavedForCountSnack.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Lift saved for 1 person} other{Lift saved for {count} people}}'**
  String liftSavedForCountSnack(int count);

  /// No description provided for @undoBtn.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undoBtn;

  /// No description provided for @liftUndoneSnack.
  ///
  /// In en, this message translates to:
  /// **'Lift undone.'**
  String get liftUndoneSnack;

  /// No description provided for @addLiftFabLabel.
  ///
  /// In en, this message translates to:
  /// **'Add Lift'**
  String get addLiftFabLabel;

  /// No description provided for @reportBtnShort.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get reportBtnShort;

  /// No description provided for @studentsInGroupCount.
  ///
  /// In en, this message translates to:
  /// **'{count} students in group'**
  String studentsInGroupCount(int count);

  /// No description provided for @noGroupYetTitle.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have a ski group in this camp yet.'**
  String get noGroupYetTitle;

  /// No description provided for @groupStudentsHeader.
  ///
  /// In en, this message translates to:
  /// **'Group Students ({count})'**
  String groupStudentsHeader(int count);

  /// No description provided for @addStudentShortBtn.
  ///
  /// In en, this message translates to:
  /// **'Student'**
  String get addStudentShortBtn;

  /// No description provided for @noStudentsInGroupHint.
  ///
  /// In en, this message translates to:
  /// **'No students in your group yet. Tap \"Student\" to add.'**
  String get noStudentsInGroupHint;

  /// No description provided for @guestsTransferredTodayHeader.
  ///
  /// In en, this message translates to:
  /// **'Guests / transferred lifts today ({count})'**
  String guestsTransferredTodayHeader(int count);

  /// No description provided for @campCodeExpiredShort.
  ///
  /// In en, this message translates to:
  /// **'This camp code has expired.'**
  String get campCodeExpiredShort;

  /// No description provided for @campStatusBadgeLocked.
  ///
  /// In en, this message translates to:
  /// **'LOCKED'**
  String get campStatusBadgeLocked;

  /// No description provided for @campStatusBadgeArchived.
  ///
  /// In en, this message translates to:
  /// **'ARCHIVED'**
  String get campStatusBadgeArchived;

  /// No description provided for @campStatusBadgeLive.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get campStatusBadgeLive;

  /// No description provided for @campStatusBadgeUpcoming.
  ///
  /// In en, this message translates to:
  /// **'UPCOMING'**
  String get campStatusBadgeUpcoming;

  /// No description provided for @campStatusBadgePast.
  ///
  /// In en, this message translates to:
  /// **'PAST'**
  String get campStatusBadgePast;

  /// No description provided for @fabFromExcel.
  ///
  /// In en, this message translates to:
  /// **'From Excel (.xlsx)'**
  String get fabFromExcel;

  /// No description provided for @fabCreateManual.
  ///
  /// In en, this message translates to:
  /// **'Create manually'**
  String get fabCreateManual;

  /// No description provided for @emptyCampsAdminHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the + button below to import camps from Excel (.xlsx) or create one manually.'**
  String get emptyCampsAdminHint;

  /// No description provided for @campsShownCount.
  ///
  /// In en, this message translates to:
  /// **'{count} camps shown'**
  String campsShownCount(int count);

  /// No description provided for @pastCampsChip.
  ///
  /// In en, this message translates to:
  /// **'{prefix}Past ({count})'**
  String pastCampsChip(String prefix, int count);

  /// No description provided for @pendingInstructorsBanner.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 instructor awaiting approval} other{{count} instructors awaiting approval}}'**
  String pendingInstructorsBanner(int count);

  /// No description provided for @noActiveOrUpcomingCamps.
  ///
  /// In en, this message translates to:
  /// **'No active or upcoming camps right now.'**
  String get noActiveOrUpcomingCamps;

  /// No description provided for @showPastCampsBtn.
  ///
  /// In en, this message translates to:
  /// **'Show past camps ({count})'**
  String showPastCampsBtn(int count);

  /// No description provided for @roleManagerBadge.
  ///
  /// In en, this message translates to:
  /// **'MANAGER'**
  String get roleManagerBadge;

  /// No description provided for @roleAdminBadge.
  ///
  /// In en, this message translates to:
  /// **'ADMIN'**
  String get roleAdminBadge;

  /// No description provided for @roleInstructorBadge.
  ///
  /// In en, this message translates to:
  /// **'INSTRUCTOR'**
  String get roleInstructorBadge;

  /// No description provided for @campPendingCountBadge.
  ///
  /// In en, this message translates to:
  /// **'{count} pending'**
  String campPendingCountBadge(int count);

  /// No description provided for @codeCopiedSnack.
  ///
  /// In en, this message translates to:
  /// **'Code copied: {code}'**
  String codeCopiedSnack(String code);

  /// No description provided for @campActiveCheckBadge.
  ///
  /// In en, this message translates to:
  /// **'Active ✓'**
  String get campActiveCheckBadge;

  /// No description provided for @campTypeAdultSki.
  ///
  /// In en, this message translates to:
  /// **'Adult Ski'**
  String get campTypeAdultSki;

  /// No description provided for @campTypeSnowboard.
  ///
  /// In en, this message translates to:
  /// **'Snowboard'**
  String get campTypeSnowboard;

  /// No description provided for @campTypeAdultMixed.
  ///
  /// In en, this message translates to:
  /// **'Ski & Snowboard'**
  String get campTypeAdultMixed;

  /// No description provided for @campTypeAdolescents.
  ///
  /// In en, this message translates to:
  /// **'Adolescents'**
  String get campTypeAdolescents;

  /// No description provided for @campTypeKids.
  ///
  /// In en, this message translates to:
  /// **'Kids Camp (A + C)'**
  String get campTypeKids;

  /// No description provided for @campTypeSkiTouring.
  ///
  /// In en, this message translates to:
  /// **'Ski Touring (Multi-resort)'**
  String get campTypeSkiTouring;

  /// No description provided for @campTypeSkiTouringShort.
  ///
  /// In en, this message translates to:
  /// **'Ski Touring'**
  String get campTypeSkiTouringShort;

  /// No description provided for @importExcelTitle.
  ///
  /// In en, this message translates to:
  /// **'Import Camps from Excel (.xlsx)'**
  String get importExcelTitle;

  /// No description provided for @importExcelDescription.
  ///
  /// In en, this message translates to:
  /// **'Files are parsed locally and saved directly to Firestore with you automatically set as Camp Manager and an expiring invite code.'**
  String get importExcelDescription;

  /// No description provided for @importExcelShift2027.
  ///
  /// In en, this message translates to:
  /// **'Automatically shift dates to 2027'**
  String get importExcelShift2027;

  /// No description provided for @importExcelEmptyCamp.
  ///
  /// In en, this message translates to:
  /// **'Empty camp (students, deposits, cards — skip old points)'**
  String get importExcelEmptyCamp;

  /// No description provided for @importExcelChooseFiles.
  ///
  /// In en, this message translates to:
  /// **'Choose .xlsx files (multi-select)'**
  String get importExcelChooseFiles;

  /// No description provided for @importExcelChangeFiles.
  ///
  /// In en, this message translates to:
  /// **'Change files ({count} selected)'**
  String importExcelChangeFiles(int count);

  /// No description provided for @importExcelSummaryCounts.
  ///
  /// In en, this message translates to:
  /// **'{students} students · {cards} cards · {lifts} lifts'**
  String importExcelSummaryCounts(int students, int cards, int lifts);

  /// No description provided for @importExcelCodeExpires.
  ///
  /// In en, this message translates to:
  /// **'Code: {code} (expires {date})'**
  String importExcelCodeExpires(String code, String date);

  /// No description provided for @importExcelSuccessSnack.
  ///
  /// In en, this message translates to:
  /// **'Imported {count} camps into Firestore ✓'**
  String importExcelSuccessSnack(int count);

  /// No description provided for @importCountBtn.
  ///
  /// In en, this message translates to:
  /// **'Import ({count})'**
  String importCountBtn(int count);

  /// No description provided for @createNewCampTitle.
  ///
  /// In en, this message translates to:
  /// **'Create New Camp'**
  String get createNewCampTitle;

  /// No description provided for @campCreatedSnack.
  ///
  /// In en, this message translates to:
  /// **'Camp created ✓ Code: {code}'**
  String campCreatedSnack(String code);

  /// No description provided for @createCampBtn.
  ///
  /// In en, this message translates to:
  /// **'Create Camp'**
  String get createCampBtn;

  /// No description provided for @campNameHintLabel.
  ///
  /// In en, this message translates to:
  /// **'Camp name (e.g. Ski Touring - 2027)'**
  String get campNameHintLabel;

  /// No description provided for @campTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Camp type'**
  String get campTypeLabel;

  /// No description provided for @instructorInviteCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Instructor invite code'**
  String get instructorInviteCodeLabel;

  /// No description provided for @campManagersSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Camp Managers (Co-leads)'**
  String get campManagersSheetTitle;

  /// No description provided for @campManagersSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Any active colleague selected here gets camp-level management rights strictly for this camp.'**
  String get campManagersSheetSubtitle;

  /// No description provided for @enrolledInstructorsSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Enrolled Camp Instructors'**
  String get enrolledInstructorsSheetTitle;

  /// No description provided for @editCampTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Camp'**
  String get editCampTitle;

  /// No description provided for @campUpdatedSnack.
  ///
  /// In en, this message translates to:
  /// **'Camp updated ✓'**
  String get campUpdatedSnack;

  /// No description provided for @campNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Camp name'**
  String get campNameLabel;

  /// No description provided for @campStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Camp status'**
  String get campStatusLabel;

  /// No description provided for @campStatusOptionActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get campStatusOptionActive;

  /// No description provided for @campStatusOptionLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked (read-only)'**
  String get campStatusOptionLocked;

  /// No description provided for @campStatusOptionArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived (past)'**
  String get campStatusOptionArchived;

  /// No description provided for @deleteCampDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete camp permanently?'**
  String get deleteCampDialogTitle;

  /// No description provided for @deleteCampDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to permanently delete \"{campName}\" and all its students, groups, and lift events?'**
  String deleteCampDialogBody(String campName);

  /// No description provided for @deleteCampBtn.
  ///
  /// In en, this message translates to:
  /// **'Delete camp'**
  String get deleteCampBtn;

  /// No description provided for @campNotFound.
  ///
  /// In en, this message translates to:
  /// **'Camp not found.'**
  String get campNotFound;

  /// No description provided for @editCampTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit camp'**
  String get editCampTooltip;

  /// No description provided for @bentoStudentsLabel.
  ///
  /// In en, this message translates to:
  /// **'Students'**
  String get bentoStudentsLabel;

  /// No description provided for @bentoGroupsLabel.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get bentoGroupsLabel;

  /// No description provided for @bentoCardsLabel.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get bentoCardsLabel;

  /// No description provided for @activeCampGoToGroupBtn.
  ///
  /// In en, this message translates to:
  /// **'Active camp ✓ · Go to My Group'**
  String get activeCampGoToGroupBtn;

  /// No description provided for @openInMyGroupBtn.
  ///
  /// In en, this message translates to:
  /// **'Open in My Group'**
  String get openInMyGroupBtn;

  /// No description provided for @campPendingInstructorsTitle.
  ///
  /// In en, this message translates to:
  /// **'Pending Instructors ({count})'**
  String campPendingInstructorsTitle(int count);

  /// No description provided for @campPendingInstructorsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Entered this camp code and are waiting for your approval.'**
  String get campPendingInstructorsSubtitle;

  /// No description provided for @infoAndScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Info & Schedule'**
  String get infoAndScheduleTitle;

  /// No description provided for @inviteCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Invite code'**
  String get inviteCodeLabel;

  /// No description provided for @groupsSectionHeader.
  ///
  /// In en, this message translates to:
  /// **'Groups ({count})'**
  String groupsSectionHeader(int count);

  /// No description provided for @noGroupsCreatedYet.
  ///
  /// In en, this message translates to:
  /// **'No ski groups created in this camp yet.'**
  String get noGroupsCreatedYet;

  /// No description provided for @studentsCountWord.
  ///
  /// In en, this message translates to:
  /// **'students'**
  String get studentsCountWord;

  /// No description provided for @noStudentsAssignedYet.
  ///
  /// In en, this message translates to:
  /// **'No students assigned yet.'**
  String get noStudentsAssignedYet;

  /// No description provided for @unassignedParticipantsHeader.
  ///
  /// In en, this message translates to:
  /// **'Unassigned participants ({count})'**
  String unassignedParticipantsHeader(int count);

  /// No description provided for @instructorsSectionHeader.
  ///
  /// In en, this message translates to:
  /// **'Instructors ({count})'**
  String instructorsSectionHeader(int count);

  /// No description provided for @managersCountBtn.
  ///
  /// In en, this message translates to:
  /// **'Managers ({count})'**
  String managersCountBtn(int count);

  /// No description provided for @enrolledCountBtn.
  ///
  /// In en, this message translates to:
  /// **'Enrolled ({count})'**
  String enrolledCountBtn(int count);

  /// No description provided for @instructorsEnrolledSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} instructors enrolled in app.'**
  String instructorsEnrolledSummary(int count);

  /// No description provided for @appEnrolledLabel.
  ///
  /// In en, this message translates to:
  /// **'App enrolled'**
  String get appEnrolledLabel;

  /// No description provided for @editProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile Details'**
  String get editProfileTitle;

  /// No description provided for @editProfilePhoneNote.
  ///
  /// In en, this message translates to:
  /// **'Your phone number can also be used to sign in to the app.'**
  String get editProfilePhoneNote;

  /// No description provided for @profileUpdatedSnack.
  ///
  /// In en, this message translates to:
  /// **'Profile updated ✓'**
  String get profileUpdatedSnack;

  /// No description provided for @biometricEnableReason.
  ///
  /// In en, this message translates to:
  /// **'Verify Fingerprint or Face ID to enable quick biometric unlock'**
  String get biometricEnableReason;

  /// No description provided for @biometricEnabledSnack.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint / Face ID enabled ✓'**
  String get biometricEnabledSnack;

  /// No description provided for @biometricEnableFailedSnack.
  ///
  /// In en, this message translates to:
  /// **'Activation cancelled or biometric sensor unavailable.'**
  String get biometricEnableFailedSnack;

  /// No description provided for @biometricDisabledSnack.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint / Face ID disabled.'**
  String get biometricDisabledSnack;

  /// No description provided for @manageUsersSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Instructors & Account Approvals ({count})'**
  String manageUsersSheetTitle(int count);

  /// No description provided for @manageUsersManagerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'As Camp Manager you can approve or reject requests for your camps.'**
  String get manageUsersManagerSubtitle;

  /// No description provided for @approveBtn.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approveBtn;

  /// No description provided for @deactivateAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Deactivate account?'**
  String get deactivateAccountTitle;

  /// No description provided for @deactivateAccountBody.
  ///
  /// In en, this message translates to:
  /// **'{name} will lose access to camps until reactivated.'**
  String deactivateAccountBody(String name);

  /// No description provided for @deactivateBtn.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get deactivateBtn;

  /// No description provided for @roleOptionInstructor.
  ///
  /// In en, this message translates to:
  /// **'Role: Instructor'**
  String get roleOptionInstructor;

  /// No description provided for @roleOptionCampManager.
  ///
  /// In en, this message translates to:
  /// **'Role: Camp Manager'**
  String get roleOptionCampManager;

  /// No description provided for @roleOptionAdmin.
  ///
  /// In en, this message translates to:
  /// **'Role: Admin'**
  String get roleOptionAdmin;

  /// No description provided for @deactivateAccountMenu.
  ///
  /// In en, this message translates to:
  /// **'Deactivate account'**
  String get deactivateAccountMenu;

  /// No description provided for @profilePhotoUpdatedSnack.
  ///
  /// In en, this message translates to:
  /// **'Profile photo updated ✓'**
  String get profilePhotoUpdatedSnack;

  /// No description provided for @editNameAndPhoneTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit name & phone'**
  String get editNameAndPhoneTooltip;

  /// No description provided for @biometricSettingTitle.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint / Face ID'**
  String get biometricSettingTitle;

  /// No description provided for @biometricSubActive.
  ///
  /// In en, this message translates to:
  /// **'Active · Quick unlock on launch or manual lock'**
  String get biometricSubActive;

  /// No description provided for @biometricSubSupported.
  ///
  /// In en, this message translates to:
  /// **'Unlock the app quickly with Fingerprint or Face ID (works offline)'**
  String get biometricSubSupported;

  /// No description provided for @biometricSubUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Unavailable on this device or browser'**
  String get biometricSubUnsupported;

  /// No description provided for @adminSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Firebase Admin (v2)'**
  String get adminSectionTitle;

  /// No description provided for @managerSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Camp Manager (v2)'**
  String get managerSectionTitle;

  /// No description provided for @importExcelTileTitle.
  ///
  /// In en, this message translates to:
  /// **'Import camps from Excel (.xlsx)'**
  String get importExcelTileTitle;

  /// No description provided for @importExcelTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Upload one or more .xlsx files for 2027 directly to Firestore'**
  String get importExcelTileSubtitle;

  /// No description provided for @adminUsersTileTitle.
  ///
  /// In en, this message translates to:
  /// **'Instructors, Roles & Approvals'**
  String get adminUsersTileTitle;

  /// No description provided for @managerUsersTileTitle.
  ///
  /// In en, this message translates to:
  /// **'Approve New Instructors'**
  String get managerUsersTileTitle;

  /// No description provided for @adminUsersTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Approve accounts, assign Camp Managers, or revoke access'**
  String get adminUsersTileSubtitle;

  /// No description provided for @managerUsersTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Approve pending instructor accounts'**
  String get managerUsersTileSubtitle;

  /// No description provided for @lockBiometricTileTitle.
  ///
  /// In en, this message translates to:
  /// **'Lock (Fingerprint / Face ID)'**
  String get lockBiometricTileTitle;

  /// No description provided for @lockBiometricTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keeps 1-tap biometric unlock on Login screen'**
  String get lockBiometricTileSubtitle;

  /// No description provided for @fullSignOut.
  ///
  /// In en, this message translates to:
  /// **'Full Sign Out'**
  String get fullSignOut;

  /// No description provided for @gpxRecoveredTrackTitle.
  ///
  /// In en, this message translates to:
  /// **'Recovered GPX Track'**
  String get gpxRecoveredTrackTitle;

  /// No description provided for @gpxTrimSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Trim & Save GPX (Strava)'**
  String get gpxTrimSaveTitle;

  /// No description provided for @discardGpxDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard GPX track?'**
  String get discardGpxDialogTitle;

  /// No description provided for @discardGpxDialogBody.
  ///
  /// In en, this message translates to:
  /// **'The GPS points recorded in this session will be permanently deleted.'**
  String get discardGpxDialogBody;

  /// No description provided for @discardGpxConfirmBtn.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discardGpxConfirmBtn;

  /// No description provided for @gpxLegendKept.
  ///
  /// In en, this message translates to:
  /// **'Kept'**
  String get gpxLegendKept;

  /// No description provided for @gpxLegendTrimmed.
  ///
  /// In en, this message translates to:
  /// **'Trimmed'**
  String get gpxLegendTrimmed;

  /// No description provided for @gpxApplySuggestionBtn.
  ///
  /// In en, this message translates to:
  /// **'Apply suggestion'**
  String get gpxApplySuggestionBtn;

  /// No description provided for @gpxFullTrackBtn.
  ///
  /// In en, this message translates to:
  /// **'Full track'**
  String get gpxFullTrackBtn;

  /// No description provided for @gpxTrackTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Track title (Strava)'**
  String get gpxTrackTitleLabel;

  /// No description provided for @gpxActivityTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Strava activity type'**
  String get gpxActivityTypeLabel;

  /// No description provided for @gpxSaveAndShareBtn.
  ///
  /// In en, this message translates to:
  /// **'Save & Share .gpx (Strava)'**
  String get gpxSaveAndShareBtn;

  /// No description provided for @gpxDownloadBtn.
  ///
  /// In en, this message translates to:
  /// **'Download .gpx'**
  String get gpxDownloadBtn;

  /// No description provided for @gpxSaveOnlyBtn.
  ///
  /// In en, this message translates to:
  /// **'Save only'**
  String get gpxSaveOnlyBtn;

  /// No description provided for @gpxDiscardBtn.
  ///
  /// In en, this message translates to:
  /// **'Discard track'**
  String get gpxDiscardBtn;

  /// No description provided for @gpxSpeedLabel.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get gpxSpeedLabel;

  /// No description provided for @timeNowShort.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get timeNowShort;

  /// No description provided for @gpxDownloadedSnack.
  ///
  /// In en, this message translates to:
  /// **'Downloaded: {fileName} (ready for Strava upload).'**
  String gpxDownloadedSnack(String fileName);

  /// No description provided for @gpxSavedSnack.
  ///
  /// In en, this message translates to:
  /// **'GPX saved: {distanceKm} km · {dropM}m↓'**
  String gpxSavedSnack(String distanceKm, int dropM);

  /// No description provided for @gpsErrServiceDisabledTitle.
  ///
  /// In en, this message translates to:
  /// **'Location services off'**
  String get gpsErrServiceDisabledTitle;

  /// No description provided for @gpsErrServiceDisabledSub.
  ///
  /// In en, this message translates to:
  /// **'Enable device Location Services (GPS) to record your track.'**
  String get gpsErrServiceDisabledSub;

  /// No description provided for @gpsErrSignalUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'GPS signal unavailable'**
  String get gpsErrSignalUnavailableTitle;

  /// No description provided for @gpsErrSignalUnavailableSub.
  ///
  /// In en, this message translates to:
  /// **'Could not get a GPS fix yet. Try outdoors or near a window and check that Location is enabled.'**
  String get gpsErrSignalUnavailableSub;

  /// No description provided for @gpsErrPermissionDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Location permission needed'**
  String get gpsErrPermissionDeniedTitle;

  /// No description provided for @gpsErrPermissionDeniedSub.
  ///
  /// In en, this message translates to:
  /// **'Allow location access so we can record your real GPX track.'**
  String get gpsErrPermissionDeniedSub;

  /// No description provided for @gpsErrPermissionBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Location access blocked'**
  String get gpsErrPermissionBlockedTitle;

  /// No description provided for @gpsErrPermissionBlockedSub.
  ///
  /// In en, this message translates to:
  /// **'Location access was previously blocked for this app / site.'**
  String get gpsErrPermissionBlockedSub;

  /// No description provided for @gpsPwaStepsIos.
  ///
  /// In en, this message translates to:
  /// **'1. Open Settings → Privacy & Security → Location Services → Safari Websites → While Using.\n2. Return to PdF Points and tap \"Retry GPS\".'**
  String get gpsPwaStepsIos;

  /// No description provided for @gpsPwaStepsAndroid.
  ///
  /// In en, this message translates to:
  /// **'1. Long-press the PdF Points app icon (or tap the icon next to the URL bar in Chrome) → App info / Site settings → Permissions → Location → Allow.\n2. Return here and tap \"Retry GPS\".'**
  String get gpsPwaStepsAndroid;

  /// No description provided for @gpsPwaHowToHeader.
  ///
  /// In en, this message translates to:
  /// **'How to enable in PWA (browsers block opening OS Settings directly):'**
  String get gpsPwaHowToHeader;

  /// No description provided for @openSettingsBtn.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get openSettingsBtn;

  /// No description provided for @retryGpsBtn.
  ///
  /// In en, this message translates to:
  /// **'Retry GPS'**
  String get retryGpsBtn;

  /// No description provided for @testDemoTrackBtn.
  ///
  /// In en, this message translates to:
  /// **'Test with simulated Demo track'**
  String get testDemoTrackBtn;

  /// No description provided for @realGpsStartedSnack.
  ///
  /// In en, this message translates to:
  /// **'Real GPS started — track auto-saves locally on every point.'**
  String get realGpsStartedSnack;

  /// No description provided for @trackTooShortSnack.
  ///
  /// In en, this message translates to:
  /// **'Track too short (minimum 2 GPS points). Move a few meters and try again.'**
  String get trackTooShortSnack;

  /// No description provided for @lastLiftLabel.
  ///
  /// In en, this message translates to:
  /// **'Last lift'**
  String get lastLiftLabel;

  /// No description provided for @centerMapBtn.
  ///
  /// In en, this message translates to:
  /// **'Center'**
  String get centerMapBtn;

  /// No description provided for @callBtn.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get callBtn;

  /// No description provided for @alertPinAddedSnack.
  ///
  /// In en, this message translates to:
  /// **'Alert pin added to the map.'**
  String get alertPinAddedSnack;

  /// No description provided for @alertsCoordinationTitle.
  ///
  /// In en, this message translates to:
  /// **'Alerts & Coordination'**
  String get alertsCoordinationTitle;

  /// No description provided for @showOnMapTooltip.
  ///
  /// In en, this message translates to:
  /// **'Show on map'**
  String get showOnMapTooltip;

  /// No description provided for @dropPinAndWhatsAppHeader.
  ///
  /// In en, this message translates to:
  /// **'Drop map pin + WhatsApp message'**
  String get dropPinAndWhatsAppHeader;

  /// No description provided for @alertLostSub.
  ///
  /// In en, this message translates to:
  /// **'Pick student from group + share pin on WhatsApp'**
  String get alertLostSub;

  /// No description provided for @alertEmergencySub.
  ///
  /// In en, this message translates to:
  /// **'Pick participant + GPS coordinates for fast help'**
  String get alertEmergencySub;

  /// No description provided for @alertMeetupSub.
  ///
  /// In en, this message translates to:
  /// **'Meetup pin for instructors (e.g. lunch / regroup)'**
  String get alertMeetupSub;

  /// No description provided for @alertLowPointsSub.
  ///
  /// In en, this message translates to:
  /// **'Let nearby instructors know you need points'**
  String get alertLowPointsSub;

  /// No description provided for @searchBoostActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Search Boost active (30s)'**
  String get searchBoostActiveTitle;

  /// No description provided for @searchBoostEnableTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable Search Boost (20 min · 30s)'**
  String get searchBoostEnableTitle;

  /// No description provided for @searchBoostSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Updates pin faster; auto-reverts to 3 min.'**
  String get searchBoostSubtitle;

  /// No description provided for @stopBtn.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopBtn;

  /// No description provided for @startBtn.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startBtn;

  /// No description provided for @searchStudentGroupFirstHint.
  ///
  /// In en, this message translates to:
  /// **'Search student (your group first)...'**
  String get searchStudentGroupFirstHint;

  /// No description provided for @myGroupNamedHeader.
  ///
  /// In en, this message translates to:
  /// **'My group ({groupName})'**
  String myGroupNamedHeader(String groupName);

  /// No description provided for @otherCampParticipantsHeader.
  ///
  /// In en, this message translates to:
  /// **'Other camp participants'**
  String get otherCampParticipantsHeader;

  /// No description provided for @shortDetailsOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Short details (optional)'**
  String get shortDetailsOptionalLabel;

  /// No description provided for @pinOnlyBtn.
  ///
  /// In en, this message translates to:
  /// **'Pin only'**
  String get pinOnlyBtn;

  /// No description provided for @pinAndWhatsAppBtn.
  ///
  /// In en, this message translates to:
  /// **'Pin + WhatsApp'**
  String get pinAndWhatsAppBtn;

  /// No description provided for @aStudentFallback.
  ///
  /// In en, this message translates to:
  /// **'a student'**
  String get aStudentFallback;

  /// No description provided for @alertDefaultLost.
  ///
  /// In en, this message translates to:
  /// **'Looking for {who} — anyone nearby on the slope?'**
  String alertDefaultLost(String who);

  /// No description provided for @alertDefaultEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency / injury ({who}) — need help at the pinned location!'**
  String alertDefaultEmergency(String who);

  /// No description provided for @alertDefaultMeetup.
  ///
  /// In en, this message translates to:
  /// **'Meet at the pinned location!'**
  String get alertDefaultMeetup;

  /// No description provided for @alertDefaultLowPoints.
  ///
  /// In en, this message translates to:
  /// **'Out of card points — anyone near the lift gates?'**
  String get alertDefaultLowPoints;

  /// No description provided for @noGpxTracksSavedYet.
  ///
  /// In en, this message translates to:
  /// **'No GPX tracks saved yet. Tap \"Rec GPX\" on the map to record a run.'**
  String get noGpxTracksSavedYet;

  /// No description provided for @showOnMapBtn.
  ///
  /// In en, this message translates to:
  /// **'Show on map'**
  String get showOnMapBtn;

  /// No description provided for @mapStatusSolo.
  ///
  /// In en, this message translates to:
  /// **'Solo Mode · {count} GPX tracks'**
  String mapStatusSolo(int count);

  /// No description provided for @mapStatusSearchBoost.
  ///
  /// In en, this message translates to:
  /// **'Search Boost · 30s'**
  String get mapStatusSearchBoost;

  /// No description provided for @mapStatusPinLive.
  ///
  /// In en, this message translates to:
  /// **'Pin live · 3 min'**
  String get mapStatusPinLive;

  /// No description provided for @mapStatusPoianaInstructors.
  ///
  /// In en, this message translates to:
  /// **'Poiana · {count} instructors'**
  String mapStatusPoianaInstructors(int count);

  /// No description provided for @pwaKeepScreenAwakeBanner.
  ///
  /// In en, this message translates to:
  /// **'PWA: keep screen awake · auto-saving locally'**
  String get pwaKeepScreenAwakeBanner;

  /// No description provided for @recoveredGpxBanner.
  ///
  /// In en, this message translates to:
  /// **'Recovered GPX ({count} pts)'**
  String recoveredGpxBanner(int count);

  /// No description provided for @trimAndSaveBtn.
  ///
  /// In en, this message translates to:
  /// **'Trim & Save'**
  String get trimAndSaveBtn;

  /// No description provided for @openSnowMapPistesTooltip.
  ///
  /// In en, this message translates to:
  /// **'OpenSnowMap Pistes'**
  String get openSnowMapPistesTooltip;

  /// No description provided for @myLocationGpsTooltip.
  ///
  /// In en, this message translates to:
  /// **'My location (GPS)'**
  String get myLocationGpsTooltip;

  /// No description provided for @stopGpxBtn.
  ///
  /// In en, this message translates to:
  /// **'Stop GPX'**
  String get stopGpxBtn;

  /// No description provided for @recGpxBtn.
  ///
  /// In en, this message translates to:
  /// **'Rec GPX'**
  String get recGpxBtn;

  /// No description provided for @pin3mBtn.
  ///
  /// In en, this message translates to:
  /// **'Pin 3m'**
  String get pin3mBtn;

  /// No description provided for @pinLocationBtn.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get pinLocationBtn;

  /// No description provided for @manageUsersPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Instructors & Approvals'**
  String get manageUsersPageTitle;

  /// No description provided for @manageUsersSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name, email or phone...'**
  String get manageUsersSearchHint;

  /// No description provided for @manageUsersTabPending.
  ///
  /// In en, this message translates to:
  /// **'Pending ({count})'**
  String manageUsersTabPending(int count);

  /// No description provided for @manageUsersTabActive.
  ///
  /// In en, this message translates to:
  /// **'Active ({count})'**
  String manageUsersTabActive(int count);

  /// No description provided for @manageUsersTabBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked ({count})'**
  String manageUsersTabBlocked(int count);

  /// No description provided for @manageUsersEmptyPending.
  ///
  /// In en, this message translates to:
  /// **'No pending instructor approval requests right now.'**
  String get manageUsersEmptyPending;

  /// No description provided for @manageUsersEmptyActive.
  ///
  /// In en, this message translates to:
  /// **'No active accounts found.'**
  String get manageUsersEmptyActive;

  /// No description provided for @manageUsersEmptyBlocked.
  ///
  /// In en, this message translates to:
  /// **'No blocked accounts.'**
  String get manageUsersEmptyBlocked;

  /// No description provided for @manageUsersNoSearchResults.
  ///
  /// In en, this message translates to:
  /// **'No accounts match your search.'**
  String get manageUsersNoSearchResults;

  /// No description provided for @blockedBadge.
  ///
  /// In en, this message translates to:
  /// **'BLOCKED'**
  String get blockedBadge;

  /// No description provided for @blockAccountMenu.
  ///
  /// In en, this message translates to:
  /// **'Block account'**
  String get blockAccountMenu;

  /// No description provided for @unblockAccountBtn.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get unblockAccountBtn;

  /// No description provided for @deleteProfileBtn.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteProfileBtn;

  /// No description provided for @unblockDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Unblock account?'**
  String get unblockDialogTitle;

  /// No description provided for @unblockDialogBody.
  ///
  /// In en, this message translates to:
  /// **'{name} ({email}) will be unblocked and returned to unverified status so they can enter a camp invite code again.'**
  String unblockDialogBody(String name, String email);

  /// No description provided for @unblockConfirmBtn.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get unblockConfirmBtn;

  /// No description provided for @accountUnblockedSnack.
  ///
  /// In en, this message translates to:
  /// **'{name} has been unblocked ✓'**
  String accountUnblockedSnack(String name);

  /// No description provided for @deleteBlockedDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete blocked profile?'**
  String get deleteBlockedDialogTitle;

  /// No description provided for @deleteBlockedDialogBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes {name} ({email}) from the app database (Firestore) and frees their phone number.\n\nNote: Firebase Auth email/password credentials remain until deleted from Firebase Console or Web Admin.'**
  String deleteBlockedDialogBody(String name, String email);

  /// No description provided for @deleteBlockedConfirmBtn.
  ///
  /// In en, this message translates to:
  /// **'Delete profile'**
  String get deleteBlockedConfirmBtn;

  /// No description provided for @profileDeletedSnack.
  ///
  /// In en, this message translates to:
  /// **'{name} profile deleted.'**
  String profileDeletedSnack(String name);

  /// No description provided for @directJoinToggleTitle.
  ///
  /// In en, this message translates to:
  /// **'Direct instructor enrollment'**
  String get directJoinToggleTitle;

  /// No description provided for @directJoinToggleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Instructors with this camp code join immediately without manual approval. Changes can be undone per instructor in Web Admin.'**
  String get directJoinToggleSubtitle;

  /// No description provided for @directJoinActiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Direct join'**
  String get directJoinActiveBadge;

  /// No description provided for @pendingDirectEnrolledSnack.
  ///
  /// In en, this message translates to:
  /// **'Account activated & enrolled in {campName} ✓'**
  String pendingDirectEnrolledSnack(String campName);

  /// No description provided for @pendingShortBlockBtn.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get pendingShortBlockBtn;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @manageUsersTabDeactivated.
  ///
  /// In en, this message translates to:
  /// **'Deactivated ({count})'**
  String manageUsersTabDeactivated(int count);

  /// No description provided for @manageUsersEmptyDeactivated.
  ///
  /// In en, this message translates to:
  /// **'No deactivated accounts.'**
  String get manageUsersEmptyDeactivated;

  /// No description provided for @deactivatedBadge.
  ///
  /// In en, this message translates to:
  /// **'DEACTIVATED'**
  String get deactivatedBadge;

  /// No description provided for @reactivateAccountBtn.
  ///
  /// In en, this message translates to:
  /// **'Reactivate'**
  String get reactivateAccountBtn;

  /// No description provided for @reactivateDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Reactivate account?'**
  String get reactivateDialogTitle;

  /// No description provided for @reactivateDialogBody.
  ///
  /// In en, this message translates to:
  /// **'{name} ({email}) will regain access to the app and their enrolled camps.'**
  String reactivateDialogBody(String name, String email);

  /// No description provided for @reactivateConfirmBtn.
  ///
  /// In en, this message translates to:
  /// **'Reactivate'**
  String get reactivateConfirmBtn;

  /// No description provided for @accountReactivatedSnack.
  ///
  /// In en, this message translates to:
  /// **'{name} has been reactivated ✓'**
  String accountReactivatedSnack(String name);

  /// No description provided for @accountDeactivatedSnack.
  ///
  /// In en, this message translates to:
  /// **'{name} has been deactivated.'**
  String accountDeactivatedSnack(String name);

  /// No description provided for @pendingDeactivatedTitle.
  ///
  /// In en, this message translates to:
  /// **'Account deactivated'**
  String get pendingDeactivatedTitle;

  /// No description provided for @pendingDeactivatedHeadline.
  ///
  /// In en, this message translates to:
  /// **'Your account is temporarily deactivated'**
  String get pendingDeactivatedHeadline;

  /// No description provided for @pendingDeactivatedBody.
  ///
  /// In en, this message translates to:
  /// **'Your access to PdF Points has been suspended by an administrator. Contact an administrator to reactivate your account.'**
  String get pendingDeactivatedBody;

  /// No description provided for @accountStatusDeactivatedTitle.
  ///
  /// In en, this message translates to:
  /// **'Deactivated account'**
  String get accountStatusDeactivatedTitle;

  /// No description provided for @accountStatusDeactivatedBody.
  ///
  /// In en, this message translates to:
  /// **'{name} currently has a deactivated account and cannot access the app.\n\nAn Admin can reactivate it from Settings → Instructors & Approvals → Deactivated tab.'**
  String accountStatusDeactivatedBody(String name);

  /// No description provided for @accountStatusDeactivatedBodyBy.
  ///
  /// In en, this message translates to:
  /// **'{name} currently has a deactivated account (deactivated by {by}) and cannot access the app.\n\nAn Admin can reactivate it from Settings → Instructors & Approvals → Deactivated tab.'**
  String accountStatusDeactivatedBodyBy(String name, String by);

  /// No description provided for @accountStatusBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Blocked account'**
  String get accountStatusBlockedTitle;

  /// No description provided for @accountStatusBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s account is blocked and restricted from using the instructor app.\n\nAn Admin can unblock or delete the profile from Settings → Instructors & Approvals → Blocked tab.'**
  String accountStatusBlockedBody(String name);

  /// No description provided for @accountStatusTooltipDeactivated.
  ///
  /// In en, this message translates to:
  /// **'Account deactivated — tap for info'**
  String get accountStatusTooltipDeactivated;

  /// No description provided for @accountStatusTooltipBlocked.
  ///
  /// In en, this message translates to:
  /// **'Account blocked — tap for info'**
  String get accountStatusTooltipBlocked;

  /// No description provided for @closeBtn.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeBtn;

  /// No description provided for @showCodeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Show code'**
  String get showCodeTooltip;

  /// No description provided for @hideCodeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Hide code'**
  String get hideCodeTooltip;

  /// No description provided for @codeCopiedHiddenSnack.
  ///
  /// In en, this message translates to:
  /// **'Invite code copied to clipboard ✓'**
  String get codeCopiedHiddenSnack;

  /// No description provided for @campCreatedHiddenSnack.
  ///
  /// In en, this message translates to:
  /// **'Camp created ✓'**
  String get campCreatedHiddenSnack;

  /// No description provided for @inviteCodeErrEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter an invite code.'**
  String get inviteCodeErrEmpty;

  /// No description provided for @inviteCodeErrLength.
  ///
  /// In en, this message translates to:
  /// **'Code must be between 3 and 32 characters.'**
  String get inviteCodeErrLength;

  /// No description provided for @inviteCodeErrChars.
  ///
  /// In en, this message translates to:
  /// **'Use only letters (a-z), digits, \'-\' or \'_\' (no spaces, accents, or \'/\').'**
  String get inviteCodeErrChars;

  /// No description provided for @inviteCodeHelperHint.
  ///
  /// In en, this message translates to:
  /// **'3–32 chars: letters, digits, \'-\' or \'_\' (no spaces)'**
  String get inviteCodeHelperHint;

  /// No description provided for @lockCampToggleTitle.
  ///
  /// In en, this message translates to:
  /// **'Lock camp (read-only)'**
  String get lockCampToggleTitle;

  /// No description provided for @lockCampToggleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Instructors can no longer add or edit lifts and participants in this camp.'**
  String get lockCampToggleSubtitle;

  /// No description provided for @settingsSlopeHeader.
  ///
  /// In en, this message translates to:
  /// **'SLOPE & TARIFFS'**
  String get settingsSlopeHeader;

  /// No description provided for @liftPointsSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Lift points (today)'**
  String get liftPointsSettingsTitle;

  /// No description provided for @liftPointsConfirmedProgress.
  ///
  /// In en, this message translates to:
  /// **'{confirmed}/{total} confirmed today'**
  String liftPointsConfirmedProgress(int confirmed, int total);

  /// No description provided for @liftPointsScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Lift Points'**
  String get liftPointsScreenTitle;

  /// No description provided for @liftPointsScreenSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm or adjust today\'s points for Poiana Brașov lifts. Changes sync live for all instructors.'**
  String get liftPointsScreenSubtitle;

  /// No description provided for @liftUnverifiedTodayBadge.
  ///
  /// In en, this message translates to:
  /// **'Unverified today'**
  String get liftUnverifiedTodayBadge;

  /// No description provided for @liftConfirmedByLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirmed by {name}'**
  String liftConfirmedByLabel(String name);

  /// No description provided for @liftConfirmedTodayLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirmed today'**
  String get liftConfirmedTodayLabel;

  /// No description provided for @liftUsedTodayCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 lift today} other{{count} lifts today}}'**
  String liftUsedTodayCount(int count);

  /// No description provided for @confirmBtn.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirmBtn;

  /// No description provided for @confirmAllUnverifiedBtn.
  ///
  /// In en, this message translates to:
  /// **'Confirm all unverified ({count})'**
  String confirmAllUnverifiedBtn(int count);

  /// No description provided for @allLiftsConfirmedTodayBanner.
  ///
  /// In en, this message translates to:
  /// **'All {total} lifts are confirmed for today'**
  String allLiftsConfirmedTodayBanner(int total);

  /// No description provided for @liftPointConfirmedSnack.
  ///
  /// In en, this message translates to:
  /// **'{liftName} confirmed at {points} {unit}'**
  String liftPointConfirmedSnack(String liftName, int points, String unit);

  /// No description provided for @liftPointUpdatedWithEventsSnack.
  ///
  /// In en, this message translates to:
  /// **'{liftName} → {points} {unit} (updated {count} lifts from today)'**
  String liftPointUpdatedWithEventsSnack(
    String liftName,
    int points,
    String unit,
    int count,
  );

  /// No description provided for @allLiftsConfirmedSnack.
  ///
  /// In en, this message translates to:
  /// **'Confirmed {count} lifts for today'**
  String allLiftsConfirmedSnack(int count);

  /// No description provided for @resetLiftPointsDefaultsMenu.
  ///
  /// In en, this message translates to:
  /// **'Reset to default values'**
  String get resetLiftPointsDefaultsMenu;

  /// No description provided for @resetLiftPointsDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset lift points to defaults?'**
  String get resetLiftPointsDialogTitle;

  /// No description provided for @resetLiftPointsDialogBody.
  ///
  /// In en, this message translates to:
  /// **'All Poiana Brașov lifts will be reset to standard tariffs and marked confirmed for today.'**
  String get resetLiftPointsDialogBody;

  /// No description provided for @resetLiftPointsDialogWithEventsBody.
  ///
  /// In en, this message translates to:
  /// **'All lifts will be reset to standard tariffs. There are {count} lifts today in \"{campName}\" with different points — update them as well?'**
  String resetLiftPointsDialogWithEventsBody(int count, String campName);

  /// No description provided for @resetBtn.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get resetBtn;

  /// No description provided for @resetOnlyFutureBtn.
  ///
  /// In en, this message translates to:
  /// **'Future lifts only'**
  String get resetOnlyFutureBtn;

  /// No description provided for @resetAndUpdateTodayBtn.
  ///
  /// In en, this message translates to:
  /// **'Reset & update today'**
  String get resetAndUpdateTodayBtn;

  /// No description provided for @liftPointsResetSnack.
  ///
  /// In en, this message translates to:
  /// **'Lift points reset to default values'**
  String get liftPointsResetSnack;

  /// No description provided for @liftPointsResetWithEventsSnack.
  ///
  /// In en, this message translates to:
  /// **'Points reset and {count} lifts from today updated'**
  String liftPointsResetWithEventsSnack(int count);

  /// No description provided for @retroactiveUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Update today\'s lifts too?'**
  String get retroactiveUpdateTitle;

  /// No description provided for @retroactiveUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'There {count, plural, =1{is already 1 lift recorded} other{are already {count} lifts recorded}} today for {liftName} in \"{campName}\".\n\nUpdate their points from {oldPoints} to {newPoints} {unit} as well?'**
  String retroactiveUpdateBody(
    int count,
    String liftName,
    String campName,
    int oldPoints,
    int newPoints,
    String unit,
  );

  /// No description provided for @retroactiveOnlyFutureBtn.
  ///
  /// In en, this message translates to:
  /// **'Future lifts only'**
  String get retroactiveOnlyFutureBtn;

  /// No description provided for @retroactiveUpdateBothBtn.
  ///
  /// In en, this message translates to:
  /// **'Update today too ({count})'**
  String retroactiveUpdateBothBtn(int count);

  /// No description provided for @skiDayShortLabel.
  ///
  /// In en, this message translates to:
  /// **'D{number}'**
  String skiDayShortLabel(int number);

  /// No description provided for @totalForDayLabel.
  ///
  /// In en, this message translates to:
  /// **'Total D{number}'**
  String totalForDayLabel(int number);

  /// No description provided for @offlineMapSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline Poiana Brașov map'**
  String get offlineMapSettingsTitle;

  /// No description provided for @offlineMapSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline Poiana Brașov Map'**
  String get offlineMapSheetTitle;

  /// No description provided for @offlineMapNotDownloadedShort.
  ///
  /// In en, this message translates to:
  /// **'Download map & pistes (~15 MB)'**
  String get offlineMapNotDownloadedShort;

  /// No description provided for @offlineMapCachedShort.
  ///
  /// In en, this message translates to:
  /// **'Saved offline · {mb} MB ({tiles} tiles)'**
  String offlineMapCachedShort(String mb, int tiles);

  /// No description provided for @offlineMapEmptyStatus.
  ///
  /// In en, this message translates to:
  /// **'Offline map not downloaded yet'**
  String get offlineMapEmptyStatus;

  /// No description provided for @offlineMapReadyStatus.
  ///
  /// In en, this message translates to:
  /// **'Saved offline · {mb} MB ({tiles} tiles)'**
  String offlineMapReadyStatus(String mb, int tiles);

  /// No description provided for @offlineMapPartialStatus.
  ///
  /// In en, this message translates to:
  /// **'Partially saved · {cached}/{total} tiles ({mb} MB)'**
  String offlineMapPartialStatus(int cached, int total, String mb);

  /// No description provided for @offlineMapDescription.
  ///
  /// In en, this message translates to:
  /// **'Downloads OpenStreetMap base tiles and OpenSnowMap ski pistes for Poiana Brașov & Postăvarul (zoom 13–16) so the map works with zero signal on the slope.'**
  String get offlineMapDescription;

  /// No description provided for @offlineMapDownloadingProgress.
  ///
  /// In en, this message translates to:
  /// **'Downloading... {completed}/{total} tiles'**
  String offlineMapDownloadingProgress(int completed, int total);

  /// No description provided for @offlineMapDownloadBtn.
  ///
  /// In en, this message translates to:
  /// **'Download Poiana Brașov map offline'**
  String get offlineMapDownloadBtn;

  /// No description provided for @offlineMapRedownloadBtn.
  ///
  /// In en, this message translates to:
  /// **'Refresh offline map'**
  String get offlineMapRedownloadBtn;

  /// No description provided for @offlineMapClearCacheBtn.
  ///
  /// In en, this message translates to:
  /// **'Clear offline cache ({mb} MB)'**
  String offlineMapClearCacheBtn(String mb);

  /// No description provided for @offlineMapDownloadDoneSnack.
  ///
  /// In en, this message translates to:
  /// **'Poiana Brașov map saved offline ({mb} MB)'**
  String offlineMapDownloadDoneSnack(String mb);

  /// No description provided for @offlineMapClearedSnack.
  ///
  /// In en, this message translates to:
  /// **'Offline map cache cleared'**
  String get offlineMapClearedSnack;

  /// No description provided for @offlineMapWebUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Disk offline tile cache is available in the Android / iOS app.'**
  String get offlineMapWebUnsupported;

  /// No description provided for @gpxDetectedPistesTitle.
  ///
  /// In en, this message translates to:
  /// **'Detected pistes (Poiana Brașov)'**
  String get gpxDetectedPistesTitle;

  /// No description provided for @gpxMissedLiftSuggestionTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlogged GPX lift detected'**
  String get gpxMissedLiftSuggestionTitle;

  /// No description provided for @gpxMissedLiftSuggestionBody.
  ///
  /// In en, this message translates to:
  /// **'GPX shows a lift on {liftName} at {time} not logged manually — add for your group?'**
  String gpxMissedLiftSuggestionBody(String liftName, String time);

  /// No description provided for @gpxAddMissedLiftBtn.
  ///
  /// In en, this message translates to:
  /// **'Add for group'**
  String get gpxAddMissedLiftBtn;

  /// No description provided for @gpxMissedLiftAddedSnack.
  ///
  /// In en, this message translates to:
  /// **'{liftName} added for {count} people in group'**
  String gpxMissedLiftAddedSnack(String liftName, int count);

  /// No description provided for @mapOrientationPostavaruUpTooltip.
  ///
  /// In en, this message translates to:
  /// **'Orientation: Postăvarul peak up'**
  String get mapOrientationPostavaruUpTooltip;

  /// No description provided for @mapOrientationNorthUpTooltip.
  ///
  /// In en, this message translates to:
  /// **'Orientation: North up'**
  String get mapOrientationNorthUpTooltip;

  /// No description provided for @mapBaseVectorTooltip.
  ///
  /// In en, this message translates to:
  /// **'Map: 3D Alpine (Vector)'**
  String get mapBaseVectorTooltip;

  /// No description provided for @mapBaseSatelliteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Map: HD Satellite'**
  String get mapBaseSatelliteTooltip;

  /// No description provided for @mapSkiExplorerChip.
  ///
  /// In en, this message translates to:
  /// **'Pistes & Lifts'**
  String get mapSkiExplorerChip;

  /// No description provided for @mapSkiExplorerTitle.
  ///
  /// In en, this message translates to:
  /// **'Pistes, Lifts & Landmarks'**
  String get mapSkiExplorerTitle;

  /// No description provided for @mapExplorerTabPistes.
  ///
  /// In en, this message translates to:
  /// **'Pistes'**
  String get mapExplorerTabPistes;

  /// No description provided for @mapExplorerTabLifts.
  ///
  /// In en, this message translates to:
  /// **'Lifts'**
  String get mapExplorerTabLifts;

  /// No description provided for @mapExplorerTabLandmarks.
  ///
  /// In en, this message translates to:
  /// **'Landmarks'**
  String get mapExplorerTabLandmarks;

  /// No description provided for @mapPisteDiffBlue.
  ///
  /// In en, this message translates to:
  /// **'Easy (Blue)'**
  String get mapPisteDiffBlue;

  /// No description provided for @mapPisteDiffRed.
  ///
  /// In en, this message translates to:
  /// **'Medium (Red)'**
  String get mapPisteDiffRed;

  /// No description provided for @mapPisteDiffBlack.
  ///
  /// In en, this message translates to:
  /// **'Difficult (Black)'**
  String get mapPisteDiffBlack;

  /// No description provided for @mapLiftKindCableCar.
  ///
  /// In en, this message translates to:
  /// **'Cable car'**
  String get mapLiftKindCableCar;

  /// No description provided for @mapLiftKindGondola.
  ///
  /// In en, this message translates to:
  /// **'Gondola'**
  String get mapLiftKindGondola;

  /// No description provided for @mapLiftKindChair.
  ///
  /// In en, this message translates to:
  /// **'Chairlift'**
  String get mapLiftKindChair;

  /// No description provided for @mapLiftKindPlatter.
  ///
  /// In en, this message translates to:
  /// **'Ski lift'**
  String get mapLiftKindPlatter;

  /// No description provided for @mapLandmarkMeetingPoint.
  ///
  /// In en, this message translates to:
  /// **'Meeting point'**
  String get mapLandmarkMeetingPoint;

  /// No description provided for @mapLandmarkParkingHint.
  ///
  /// In en, this message translates to:
  /// **'Meeting point · Minibus parking'**
  String get mapLandmarkParkingHint;

  /// No description provided for @mapLandmarkRescueHint.
  ///
  /// In en, this message translates to:
  /// **'Meeting point · Mountain rescue'**
  String get mapLandmarkRescueHint;

  /// No description provided for @mapLandmarkPeakHint.
  ///
  /// In en, this message translates to:
  /// **'Mountain peak · Postăvarul Massif'**
  String get mapLandmarkPeakHint;

  /// No description provided for @mapClearSelectionTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear highlight'**
  String get mapClearSelectionTooltip;

  /// No description provided for @mapStartTopPin.
  ///
  /// In en, this message translates to:
  /// **'Top'**
  String get mapStartTopPin;

  /// No description provided for @mapFinishBasePin.
  ///
  /// In en, this message translates to:
  /// **'Base'**
  String get mapFinishBasePin;

  /// No description provided for @gpxBackDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Close GPX editor?'**
  String get gpxBackDialogTitle;

  /// No description provided for @gpxBackDialogBodyDraft.
  ///
  /// In en, this message translates to:
  /// **'This track hasn\'t been saved yet. You can keep it as a draft and finish editing later from \"My GPX Tracks\".'**
  String get gpxBackDialogBodyDraft;

  /// No description provided for @gpxBackDialogBodyReTrim.
  ///
  /// In en, this message translates to:
  /// **'Your trim changes haven\'t been saved yet.'**
  String get gpxBackDialogBodyReTrim;

  /// No description provided for @gpxBackContinueBtn.
  ///
  /// In en, this message translates to:
  /// **'Continue editing'**
  String get gpxBackContinueBtn;

  /// No description provided for @gpxBackKeepDraftBtn.
  ///
  /// In en, this message translates to:
  /// **'Keep as draft'**
  String get gpxBackKeepDraftBtn;

  /// No description provided for @gpxBackDiscardChangesBtn.
  ///
  /// In en, this message translates to:
  /// **'Discard changes'**
  String get gpxBackDiscardChangesBtn;

  /// No description provided for @gpxKeptAsDraftSnack.
  ///
  /// In en, this message translates to:
  /// **'Kept as draft in My GPX Tracks.'**
  String get gpxKeptAsDraftSnack;

  /// No description provided for @gpxHistorySettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'My GPX Tracks'**
  String get gpxHistorySettingsTitle;

  /// No description provided for @gpxHistoryScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'My GPX Tracks'**
  String get gpxHistoryScreenTitle;

  /// No description provided for @gpxHistoryDraftsBadge.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unsaved draft} other{{count} unsaved drafts}}'**
  String gpxHistoryDraftsBadge(int count);

  /// No description provided for @gpxHistorySavedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 saved track} other{{count} saved tracks}}'**
  String gpxHistorySavedCount(int count);

  /// No description provided for @gpxHistoryEmptyShort.
  ///
  /// In en, this message translates to:
  /// **'No tracks recorded yet'**
  String get gpxHistoryEmptyShort;

  /// No description provided for @gpxHistoryDraftsHeader.
  ///
  /// In en, this message translates to:
  /// **'Unsaved drafts ({count})'**
  String gpxHistoryDraftsHeader(int count);

  /// No description provided for @gpxHistorySavedHeader.
  ///
  /// In en, this message translates to:
  /// **'Saved tracks ({count})'**
  String gpxHistorySavedHeader(int count);

  /// No description provided for @gpxHistoryDraftPointsLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} pts · unsaved'**
  String gpxHistoryDraftPointsLabel(int count);

  /// No description provided for @gpxHistorySoloTag.
  ///
  /// In en, this message translates to:
  /// **'Solo'**
  String get gpxHistorySoloTag;

  /// No description provided for @gpxHistoryCampTag.
  ///
  /// In en, this message translates to:
  /// **'Camp'**
  String get gpxHistoryCampTag;

  /// No description provided for @gpxHistoryReTrimBtn.
  ///
  /// In en, this message translates to:
  /// **'Re-Trim'**
  String get gpxHistoryReTrimBtn;

  /// No description provided for @gpxHistoryDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete GPX track?'**
  String get gpxHistoryDeleteTitle;

  /// No description provided for @gpxHistoryDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to permanently delete \"{name}\"?'**
  String gpxHistoryDeleteBody(String name);

  /// No description provided for @gpxHistoryDeletedSnack.
  ///
  /// In en, this message translates to:
  /// **'GPX track deleted.'**
  String get gpxHistoryDeletedSnack;

  /// No description provided for @gpxDraftDeletedSnack.
  ///
  /// In en, this message translates to:
  /// **'GPX draft deleted.'**
  String get gpxDraftDeletedSnack;

  /// No description provided for @gpxHistoryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No GPX tracks yet'**
  String get gpxHistoryEmptyTitle;

  /// No description provided for @gpxHistoryEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap \"Rec GPX\" in the Map tab to record your runs. Any stopped recording appears here automatically even if you close the modal by mistake.'**
  String get gpxHistoryEmptySubtitle;

  /// No description provided for @gpxHistoryGoToMapBtn.
  ///
  /// In en, this message translates to:
  /// **'Open Map'**
  String get gpxHistoryGoToMapBtn;

  /// No description provided for @gpxHistoryColleaguesHint.
  ///
  /// In en, this message translates to:
  /// **'Colleagues\' camp tracks can be viewed from the Tracks button on the Map.'**
  String get gpxHistoryColleaguesHint;

  /// No description provided for @gpxReTrimTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit & Re-Trim GPX'**
  String get gpxReTrimTitle;

  /// No description provided for @gpxNotifRecordingTitle.
  ///
  /// In en, this message translates to:
  /// **'PdF Points · Recording GPX'**
  String get gpxNotifRecordingTitle;

  /// No description provided for @gpxNotifRecordingBody.
  ///
  /// In en, this message translates to:
  /// **'GPS active in background — track auto-saves locally.'**
  String get gpxNotifRecordingBody;

  /// No description provided for @gpxNotifPinTitle.
  ///
  /// In en, this message translates to:
  /// **'PdF Points · Live location (3 min)'**
  String get gpxNotifPinTitle;

  /// No description provided for @gpxNotifPinBody.
  ///
  /// In en, this message translates to:
  /// **'Your instructor pin updates periodically for colleagues.'**
  String get gpxNotifPinBody;

  /// No description provided for @gpxNotifChannelName.
  ///
  /// In en, this message translates to:
  /// **'PdF Points GPS & GPX'**
  String get gpxNotifChannelName;

  /// No description provided for @gpsStreamLostNotice.
  ///
  /// In en, this message translates to:
  /// **'GPS signal temporarily lost — retrying automatically.'**
  String get gpsStreamLostNotice;

  /// No description provided for @gpsStreamStartFailedNotice.
  ///
  /// In en, this message translates to:
  /// **'Could not start GPS stream. Check location permissions.'**
  String get gpsStreamStartFailedNotice;

  /// No description provided for @gpxBatteryTipBanner.
  ///
  /// In en, this message translates to:
  /// **'For uninterrupted GPX: Battery → Unrestricted'**
  String get gpxBatteryTipBanner;

  /// No description provided for @gpxBatteryFixBtn.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get gpxBatteryFixBtn;

  /// No description provided for @myGroupNoGroupLiveTitle.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have a group yet'**
  String get myGroupNoGroupLiveTitle;

  /// No description provided for @myGroupCreateForCampSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create your group for the live camp ({campName}) to start logging lift points.'**
  String myGroupCreateForCampSubtitle(String campName);

  /// No description provided for @myGroupCreateMultiLiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a live camp and create your group to start logging lift points.'**
  String get myGroupCreateMultiLiveSubtitle;

  /// No description provided for @myGroupNoLiveCampTitle.
  ///
  /// In en, this message translates to:
  /// **'No camp currently live'**
  String get myGroupNoLiveCampTitle;

  /// No description provided for @myGroupNextCampSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Next camp: {campName} ({period}). Open it from Camps if you want to set up your group ahead of time.'**
  String myGroupNextCampSubtitle(String campName, String period);

  /// No description provided for @myGroupNoUpcomingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Open or join a camp from the Camps tab.'**
  String get myGroupNoUpcomingSubtitle;

  /// No description provided for @myGroupPickLiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your live group'**
  String get myGroupPickLiveTitle;

  /// No description provided for @myGroupPickLiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You have active groups in multiple live camps.'**
  String get myGroupPickLiveSubtitle;

  /// No description provided for @createGroupChooseCampTitle.
  ///
  /// In en, this message translates to:
  /// **'Which camp is this group for?'**
  String get createGroupChooseCampTitle;

  /// No description provided for @createGroupChooseCampSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select the live camp for your new ski group.'**
  String get createGroupChooseCampSubtitle;

  /// No description provided for @createGroupStepContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get createGroupStepContinue;

  /// No description provided for @groupActionsMenuTooltip.
  ///
  /// In en, this message translates to:
  /// **'Group options'**
  String get groupActionsMenuTooltip;

  /// No description provided for @renameGroupAction.
  ///
  /// In en, this message translates to:
  /// **'Rename group'**
  String get renameGroupAction;

  /// No description provided for @deleteGroupAction.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get deleteGroupAction;

  /// No description provided for @renameGroupDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename group'**
  String get renameGroupDialogTitle;

  /// No description provided for @groupRenamedSnack.
  ///
  /// In en, this message translates to:
  /// **'Group renamed to \"{name}\" ✓'**
  String groupRenamedSnack(String name);

  /// No description provided for @deleteGroupDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete group \"{name}\"?'**
  String deleteGroupDialogTitle(String name);

  /// No description provided for @deleteGroupEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'This group has no students. You can immediately undo if you change your mind.'**
  String get deleteGroupEmptyBody;

  /// No description provided for @deleteGroupWithStudentsBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 student will become unassigned} other{{count} students will become unassigned}} and can be picked up by another instructor. Logged lift points stay intact.'**
  String deleteGroupWithStudentsBody(int count);

  /// No description provided for @groupDeletedSnack.
  ///
  /// In en, this message translates to:
  /// **'Group \"{name}\" deleted'**
  String groupDeletedSnack(String name);

  /// No description provided for @groupRestoredSnack.
  ///
  /// In en, this message translates to:
  /// **'Group \"{name}\" restored ✓'**
  String groupRestoredSnack(String name);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ro'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ro':
      return AppLocalizationsRo();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
