import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/biometric_controller.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_avatar_image.dart';
import '../../core/ui/app_modal.dart';
import '../../core/validation/form_validators.dart';
import '../../l10n/generated/app_localizations.dart';

enum _LoginErrorType {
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

class _LoginError {
  final _LoginErrorType type;
  final String? rawMessage;

  const _LoginError(this.type, [this.rawMessage]);

  String resolve(AppLocalizations l10n) {
    switch (type) {
      case _LoginErrorType.firebaseUnavailable:
        return l10n.authErrFirebaseUnavailable;
      case _LoginErrorType.biometricFailed:
        return l10n.authErrBiometricFailed;
      case _LoginErrorType.phoneNotFound:
        return l10n.authErrPhoneNotFound;
      case _LoginErrorType.phoneAlreadyInUse:
        return l10n.authErrPhoneInUse;
      case _LoginErrorType.googleOnlyAccount:
        return l10n.authErrGoogleOnly;
      case _LoginErrorType.unauthorizedDomain:
        return l10n.authErrUnauthorizedDomain;
      case _LoginErrorType.googleNotEnabled:
        return l10n.authErrGoogleNotEnabled;
      case _LoginErrorType.emailAlreadyInUse:
        return l10n.authErrEmailInUse;
      case _LoginErrorType.invalidEmail:
        return l10n.authErrInvalidEmail;
      case _LoginErrorType.weakPassword:
        return l10n.authErrWeakPassword;
      case _LoginErrorType.tooManyRequests:
        return l10n.authErrTooManyRequests;
      case _LoginErrorType.networkFailed:
        return l10n.authErrNetwork;
      case _LoginErrorType.permissionDenied:
        return l10n.authErrPermissionDenied;
      case _LoginErrorType.invalidCredentials:
        return l10n.authErrInvalidCredentials;
      case _LoginErrorType.raw:
        return rawMessage ?? l10n.authErrInvalidCredentials;
    }
  }
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  bool _isRegister = false;
  bool _obscurePassword = true;
  bool _submittedOnce = false;
  bool _busy = false;
  bool _googleBusy = false;
  bool _biometricBusy = false;
  _LoginError? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _revalidateVisibleFieldErrors() => revalidateErroredFormFields(_formKey);

  _LoginError _classifyAuthError(Object e) {
    if (e is FormatException) {
      switch (e.message) {
        case 'PHONE_NOT_FOUND':
          return const _LoginError(_LoginErrorType.phoneNotFound);
        case 'PHONE_ALREADY_IN_USE':
          return const _LoginError(_LoginErrorType.phoneAlreadyInUse);
        case 'GOOGLE_ONLY_ACCOUNT':
          return const _LoginError(_LoginErrorType.googleOnlyAccount);
      }
    }
    final msg = e.toString();
    if (msg.contains('unauthorized-domain')) {
      return const _LoginError(_LoginErrorType.unauthorizedDomain);
    }
    if (msg.contains('operation-not-allowed')) {
      return const _LoginError(_LoginErrorType.googleNotEnabled);
    }
    if (msg.contains('email-already-in-use')) {
      return const _LoginError(_LoginErrorType.emailAlreadyInUse);
    }
    if (msg.contains('invalid-email')) {
      return const _LoginError(_LoginErrorType.invalidEmail);
    }
    if (msg.contains('weak-password')) {
      return const _LoginError(_LoginErrorType.weakPassword);
    }
    if (msg.contains('too-many-requests')) {
      return const _LoginError(_LoginErrorType.tooManyRequests);
    }
    if (msg.contains('network-request-failed')) {
      return const _LoginError(_LoginErrorType.networkFailed);
    }
    if (msg.contains('permission-denied')) {
      return const _LoginError(_LoginErrorType.permissionDenied);
    }
    if (msg.contains('invalid-credential') ||
        msg.contains('wrong-password') ||
        msg.contains('user-not-found')) {
      return const _LoginError(_LoginErrorType.invalidCredentials);
    }
    return _LoginError(
      _LoginErrorType.raw,
      msg.replaceFirst('Exception: ', ''),
    );
  }

  Future<void> _submit() async {
    setState(() => _submittedOnce = true);
    if (!_formKey.currentState!.validate()) return;
    final repo = ref.read(authRepositoryProvider);

    if (repo == null) {
      setState(
        () => _error = const _LoginError(_LoginErrorType.firebaseUnavailable),
      );
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    ref.read(authDeletedBannerProvider.notifier).state = false;

    try {
      if (_isRegister) {
        await repo.registerInstructor(
          firstName: FormValidators.normalizeName(_firstNameCtrl.text),
          lastName: FormValidators.normalizeName(_lastNameCtrl.text),
          phone: FormValidators.normalizePhone(_phoneCtrl.text),
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
        );
      } else {
        await repo.signInWithEmailOrPhone(
          identifier: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = _classifyAuthError(e));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    final repo = ref.read(authRepositoryProvider);

    if (repo == null) {
      setState(
        () => _error = const _LoginError(_LoginErrorType.firebaseUnavailable),
      );
      return;
    }

    setState(() {
      _googleBusy = true;
      _error = null;
    });
    ref.read(authDeletedBannerProvider.notifier).state = false;

    try {
      await repo.signInWithGoogle();
    } catch (e) {
      if (mounted) {
        setState(() => _error = _classifyAuthError(e));
      }
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  Future<void> _unlockWithBiometrics() async {
    final l10n = ref.read(l10nProvider);
    setState(() {
      _biometricBusy = true;
      _error = null;
    });
    try {
      final ok = await ref
          .read(biometricControllerProvider.notifier)
          .unlockWithBiometrics(reason: l10n.authBiometricReason);
      if (!ok && mounted) {
        setState(
          () => _error = const _LoginError(_LoginErrorType.biometricFailed),
        );
      }
    } finally {
      if (mounted) setState(() => _biometricBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AppLang>(appLangProvider, (prev, next) {
      if (prev != next) {
        _revalidateVisibleFieldErrors();
      }
    });

    final l10n = ref.watch(l10nProvider);
    final lang = ref.watch(appLangProvider);
    final isRo = lang == AppLang.ro;
    final currentUser = ref.watch(currentUserProvider).valueOrNull;
    final biometric = ref.watch(biometricControllerProvider);
    final isBiometricLocked = biometric.isLockedFor(currentUser?.uid);
    final showDeletedBanner = ref.watch(authDeletedBannerProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = AppTheme.accentPrimary(context);
    final anyBusy = _busy || _googleBusy || _biometricBusy;
    final liveValidateMode = _submittedOnce
        ? AutovalidateMode.always
        : AutovalidateMode.onUserInteraction;
    final identifierIsPhone =
        !_isRegister && FormValidators.looksLikePhone(_emailCtrl.text);
    final resolvedError = _error?.resolve(l10n);

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 62, 20, 18),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            gradient: isDark
                                ? AppTheme.darkHeaderGradient
                                : AppTheme.headerGradient,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: AppTheme.cardShadows(context),
                          ),
                          padding: const EdgeInsets.all(11),
                          child: Image.asset(
                            'assets/images/logo.png',
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.downhill_skiing_rounded,
                              color: Colors.white,
                              size: 36,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.appTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.subtitleLogin,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppTheme.mutedText(context),
                        ),
                      ),
                      if (showDeletedBanner) ...[
                        const SizedBox(height: 14),
                        Container(
                          key: const Key('account_deleted_banner'),
                          padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
                          decoration: BoxDecoration(
                            color: AppTheme.amber.withValues(alpha: 0.13),
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusControl),
                            border: Border.all(
                              color: AppTheme.amber.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                color: AppTheme.amber,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  l10n.authDeletedBanner,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  ref
                                      .read(authDeletedBannerProvider.notifier)
                                      .state = false;
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      if (isBiometricLocked)
                        Container(
                          key: const Key('biometric_unlock_card'),
                          decoration: AppTheme.cardDecoration(context),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Center(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: AppPhotoView(
                                    photoUrl: currentUser?.photoUrl ??
                                        biometric.cachedPhotoUrl,
                                    width: 58,
                                    height: 58,
                                    fallback: Container(
                                      width: 58,
                                      height: 58,
                                      decoration: const BoxDecoration(
                                        gradient: AppTheme.headerGradient,
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        (currentUser?.firstName.isNotEmpty ==
                                                    true
                                                ? currentUser!.firstName[0]
                                                : (biometric.cachedName
                                                            ?.isNotEmpty ==
                                                        true
                                                    ? biometric.cachedName![0]
                                                    : 'I'))
                                            .toUpperCase(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                l10n.authWelcomeBack(
                                  currentUser?.firstName.isNotEmpty == true
                                      ? currentUser!.firstName
                                      : (biometric.cachedName ?? 'Instructor'),
                                ),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                currentUser?.email ??
                                    biometric.cachedEmail ??
                                    '',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppTheme.mutedText(context),
                                ),
                              ),
                              if (resolvedError != null) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color:
                                        AppTheme.crimson.withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppTheme.crimson
                                          .withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Text(
                                    resolvedError,
                                    style: const TextStyle(
                                      color: AppTheme.crimson,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                key: const Key('biometric_unlock_btn'),
                                onPressed:
                                    anyBusy ? null : _unlockWithBiometrics,
                                icon: _biometricBusy
                                    ? SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color:
                                              AppTheme.onAccentPrimary(context),
                                        ),
                                      )
                                    : const Icon(
                                        Icons.fingerprint_rounded,
                                        size: 22,
                                      ),
                                label: Text(l10n.authBiometricButton),
                              ),
                              const SizedBox(height: 10),
                              TextButton.icon(
                                key: const Key('biometric_switch_account_btn'),
                                onPressed:
                                    anyBusy ? null : () => signOutAll(ref),
                                icon: const Icon(
                                  Icons.switch_account_outlined,
                                  size: 18,
                                ),
                                label: Text(l10n.authBiometricSwitchAccount),
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          decoration: AppTheme.cardDecoration(context),
                          padding: const EdgeInsets.all(18),
                          child: Form(
                            key: _formKey,
                            autovalidateMode: AutovalidateMode.disabled,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (_isRegister) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: primary.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(
                                        AppTheme.radiusSmall,
                                      ),
                                      border: Border.all(
                                        color: primary.withValues(alpha: 0.2),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.shield_outlined,
                                          size: 16,
                                          color: primary,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            l10n.instructorsOnlyNotice,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: primary,
                                              height: 1.3,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: TextFormField(
                                          key: const Key('register_first_name_input'),
                                          controller: _firstNameCtrl,
                                          autovalidateMode: liveValidateMode,
                                          textCapitalization:
                                              TextCapitalization.words,
                                          textInputAction: TextInputAction.next,
                                          decoration: InputDecoration(
                                            labelText: l10n.firstName,
                                            errorMaxLines: 2,
                                          ),
                                          validator: (v) =>
                                              FormValidators.validatePersonName(
                                            v,
                                            isRo: isRo,
                                            isFirstName: true,
                                            l10n: ref.read(l10nProvider),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: TextFormField(
                                          key: const Key('register_last_name_input'),
                                          controller: _lastNameCtrl,
                                          autovalidateMode: liveValidateMode,
                                          textCapitalization:
                                              TextCapitalization.words,
                                          textInputAction: TextInputAction.next,
                                          decoration: InputDecoration(
                                            labelText: l10n.lastName,
                                            errorMaxLines: 2,
                                          ),
                                          validator: (v) =>
                                              FormValidators.validatePersonName(
                                            v,
                                            isRo: isRo,
                                            isFirstName: false,
                                            l10n: ref.read(l10nProvider),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    key: const Key('register_phone_input'),
                                    controller: _phoneCtrl,
                                    autovalidateMode: liveValidateMode,
                                    keyboardType: TextInputType.phone,
                                    textInputAction: TextInputAction.next,
                                    decoration: InputDecoration(
                                      labelText: l10n.phoneRequired,
                                      hintText: l10n.phoneHint,
                                      prefixIcon:
                                          const Icon(Icons.phone_outlined),
                                      errorMaxLines: 2,
                                    ),
                                    validator: (v) =>
                                        FormValidators.validatePhone(
                                      v,
                                      isRo: isRo,
                                      required: true,
                                      l10n: ref.read(l10nProvider),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                TextFormField(
                                  key: const Key('auth_email_input'),
                                  controller: _emailCtrl,
                                  autovalidateMode: liveValidateMode,
                                  keyboardType: _isRegister
                                      ? TextInputType.emailAddress
                                      : TextInputType.text,
                                  textInputAction: TextInputAction.next,
                                  onChanged: (_) {
                                    if (!_isRegister) setState(() {});
                                  },
                                  decoration: InputDecoration(
                                    labelText: _isRegister
                                        ? l10n.email
                                        : l10n.emailOrPhone,
                                    hintText: _isRegister
                                        ? l10n.emailHint
                                        : l10n.emailOrPhoneHint,
                                    prefixIcon: Icon(
                                      identifierIsPhone
                                          ? Icons.phone_outlined
                                          : Icons.email_outlined,
                                    ),
                                    errorMaxLines: 2,
                                  ),
                                  validator: (v) => _isRegister
                                      ? FormValidators.validateEmail(
                                          v,
                                          isRo: isRo,
                                          l10n: ref.read(l10nProvider),
                                        )
                                      : FormValidators.validateLoginIdentifier(
                                          v,
                                          isRo: isRo,
                                          l10n: ref.read(l10nProvider),
                                        ),
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  key: const Key('auth_password_input'),
                                  controller: _passwordCtrl,
                                  autovalidateMode: liveValidateMode,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _submit(),
                                  decoration: InputDecoration(
                                    labelText: l10n.password,
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    errorMaxLines: 2,
                                    suffixIcon: IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        size: 19,
                                      ),
                                      onPressed: () => setState(
                                        () => _obscurePassword =
                                            !_obscurePassword,
                                      ),
                                    ),
                                  ),
                                  validator: (v) =>
                                      FormValidators.validatePassword(
                                    v,
                                    isRo: isRo,
                                    l10n: ref.read(l10nProvider),
                                  ),
                                ),
                                if (resolvedError != null) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    key: const Key('login_error_banner'),
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppTheme.crimson
                                          .withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: AppTheme.crimson
                                            .withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: Text(
                                      resolvedError,
                                      style: const TextStyle(
                                        color: AppTheme.crimson,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 16),
                                FilledButton(
                                  key: const Key('email_sign_in_btn'),
                                  onPressed: anyBusy ? null : _submit,
                                  child: _busy
                                      ? SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            color: AppTheme.onAccentPrimary(
                                                context),
                                          ),
                                        )
                                      : Text(
                                          _isRegister
                                              ? l10n.register
                                              : l10n.signIn,
                                        ),
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Divider(
                                          color: AppTheme.subtleBorder(context),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                        child: Text(
                                          l10n.orDivider,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: AppTheme.mutedText(context),
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Divider(
                                          color: AppTheme.subtleBorder(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                OutlinedButton(
                                  key: const Key('google_sign_in_btn'),
                                  onPressed: anyBusy ? null : _signInWithGoogle,
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: isDark
                                        ? AppTheme.darkCanvas
                                        : AppTheme.snowCanvas,
                                    foregroundColor: isDark
                                        ? Colors.white
                                        : AppTheme.inkDark,
                                    side: BorderSide(
                                      color: AppTheme.subtleBorder(context),
                                    ),
                                    minimumSize:
                                        const Size(double.infinity, 48),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        AppTheme.radiusControl,
                                      ),
                                    ),
                                  ),
                                  child: _googleBusy
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                          ),
                                        )
                                      : Row(
                                          mainAxisSize: MainAxisSize.min,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            const _GoogleGIcon(size: 19),
                                            const SizedBox(width: 10),
                                            Flexible(
                                              child: Text(
                                                l10n.continueWithGoogle,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                                const SizedBox(height: 8),
                                TextButton(
                                  key: const Key('toggle_register_mode_btn'),
                                  onPressed: anyBusy
                                      ? null
                                      : () => setState(() {
                                            _isRegister = !_isRegister;
                                            _submittedOnce = false;
                                            _error = null;
                                          }),
                                  child: Text(
                                    _isRegister
                                        ? l10n.switchToLogin
                                        : l10n.switchToRegister,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 16,
              child: SegmentedButton<AppLang>(
                key: const Key('login_lang_switch'),
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                ),
                segments: const [
                  ButtonSegment(value: AppLang.ro, label: Text('RO')),
                  ButtonSegment(value: AppLang.en, label: Text('EN')),
                ],
                selected: {lang},
                onSelectionChanged: (set) {
                  ref.read(appLangProvider.notifier).setLang(set.first);
                },
                showSelectedIcon: false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Crisp vector 4-color Google "G" emblem (zero external asset/network dependency).
class _GoogleGIcon extends StatelessWidget {
  final double size;

  const _GoogleGIcon({this.size = 20});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleGPainter()),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.21;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: (size.width - stroke) / 2,
    );

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -math.pi * 0.80, math.pi * 0.56, false, paint);

    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, math.pi * 0.80, math.pi * 0.42, false, paint);

    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, math.pi * 0.24, math.pi * 0.58, false, paint);

    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -math.pi * 0.02, math.pi * 0.30, false, paint);

    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.square;
    final midY = size.height * 0.52;
    canvas.drawLine(
      Offset(size.width * 0.52, midY),
      Offset(size.width * 0.89, midY),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
