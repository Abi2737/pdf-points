import '../../../l10n/generated/app_localizations.dart';

enum LoginErrorType {
  firebaseUnavailable,
  biometricFailed,
  phoneNotFound,
  phoneAlreadyInUse,
  googleOnlyAccount,
  unauthorizedDomain,
  googleNotEnabled,
  emailAlreadyInUse,
  invalidEmail,
  weakPassword,
  tooManyRequests,
  networkFailed,
  permissionDenied,
  invalidCredentials,
  raw,
}

class LoginError {
  final LoginErrorType type;
  final String? rawMessage;

  const LoginError(this.type, [this.rawMessage]);

  String resolve(AppLocalizations l10n) {
    switch (type) {
      case LoginErrorType.firebaseUnavailable:
        return l10n.authErrFirebaseUnavailable;
      case LoginErrorType.biometricFailed:
        return l10n.authErrBiometricFailed;
      case LoginErrorType.phoneNotFound:
        return l10n.authErrPhoneNotFound;
      case LoginErrorType.phoneAlreadyInUse:
        return l10n.authErrPhoneInUse;
      case LoginErrorType.googleOnlyAccount:
        return l10n.authErrGoogleOnly;
      case LoginErrorType.unauthorizedDomain:
        return l10n.authErrUnauthorizedDomain;
      case LoginErrorType.googleNotEnabled:
        return l10n.authErrGoogleNotEnabled;
      case LoginErrorType.emailAlreadyInUse:
        return l10n.authErrEmailInUse;
      case LoginErrorType.invalidEmail:
        return l10n.authErrInvalidEmail;
      case LoginErrorType.weakPassword:
        return l10n.authErrWeakPassword;
      case LoginErrorType.tooManyRequests:
        return l10n.authErrTooManyRequests;
      case LoginErrorType.networkFailed:
        return l10n.authErrNetwork;
      case LoginErrorType.permissionDenied:
        return l10n.authErrPermissionDenied;
      case LoginErrorType.invalidCredentials:
        return l10n.authErrInvalidCredentials;
      case LoginErrorType.raw:
        return rawMessage ?? l10n.authErrInvalidCredentials;
    }
  }
}

LoginError classifyLoginAuthError(Object e) {
  if (e is FormatException) {
    switch (e.message) {
      case 'PHONE_NOT_FOUND':
        return const LoginError(LoginErrorType.phoneNotFound);
      case 'PHONE_ALREADY_IN_USE':
        return const LoginError(LoginErrorType.phoneAlreadyInUse);
      case 'GOOGLE_ONLY_ACCOUNT':
        return const LoginError(LoginErrorType.googleOnlyAccount);
    }
  }
  final msg = e.toString();
  if (msg.contains('unauthorized-domain')) {
    return const LoginError(LoginErrorType.unauthorizedDomain);
  }
  if (msg.contains('operation-not-allowed')) {
    return const LoginError(LoginErrorType.googleNotEnabled);
  }
  if (msg.contains('email-already-in-use')) {
    return const LoginError(LoginErrorType.emailAlreadyInUse);
  }
  if (msg.contains('invalid-email')) {
    return const LoginError(LoginErrorType.invalidEmail);
  }
  if (msg.contains('weak-password')) {
    return const LoginError(LoginErrorType.weakPassword);
  }
  if (msg.contains('too-many-requests')) {
    return const LoginError(LoginErrorType.tooManyRequests);
  }
  if (msg.contains('network-request-failed')) {
    return const LoginError(LoginErrorType.networkFailed);
  }
  if (msg.contains('permission-denied')) {
    return const LoginError(LoginErrorType.permissionDenied);
  }
  if (msg.contains('invalid-credential') ||
      msg.contains('wrong-password') ||
      msg.contains('user-not-found')) {
    return const LoginError(LoginErrorType.invalidCredentials);
  }
  return LoginError(
    LoginErrorType.raw,
    msg.replaceFirst('Exception: ', ''),
  );
}
