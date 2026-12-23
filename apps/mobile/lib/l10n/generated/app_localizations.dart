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
  /// **'+40 722 123 456'**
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
  /// **'RO mobile number must have 10 digits'**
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
  /// **'Camp invite code (e.g. adulti-3-2027)'**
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
  /// **'+ Add new student (missing from list)'**
  String get addMissingStudent;

  /// No description provided for @addedByInstructorBadge.
  ///
  /// In en, this message translates to:
  /// **'Added by instructor'**
  String get addedByInstructorBadge;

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
