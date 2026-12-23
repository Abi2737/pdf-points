import '../../../l10n/generated/app_localizations.dart';

enum PendingError {
  incompleteProfile,
  emptyCode,
  expiredCode,
  phoneAlreadyInUse,
  invalidCode,
  accountBlocked,
  submitFailed,
}

String resolvePendingError(PendingError error, AppLocalizations l10n) {
  switch (error) {
    case PendingError.incompleteProfile:
      return l10n.pendingErrIncompleteProfile;
    case PendingError.emptyCode:
      return l10n.pendingErrEmptyCode;
    case PendingError.expiredCode:
      return l10n.pendingErrExpiredCode;
    case PendingError.phoneAlreadyInUse:
      return l10n.pendingErrPhoneInUse;
    case PendingError.invalidCode:
      return l10n.pendingErrInvalidCode;
    case PendingError.accountBlocked:
      return l10n.pendingErrAccountBlocked;
    case PendingError.submitFailed:
      return l10n.pendingErrSubmitFailed;
  }
}

PendingError classifyPendingFormatException(FormatException e) {
  if (e.message == 'EXPIRED_CODE') {
    return PendingError.expiredCode;
  }
  if (e.message == 'PHONE_ALREADY_IN_USE') {
    return PendingError.phoneAlreadyInUse;
  }
  if (e.message == 'ACCOUNT_BLOCKED') {
    return PendingError.accountBlocked;
  }
  return PendingError.invalidCode;
}
