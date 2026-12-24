import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/biometric_controller.dart';
import '../../core/l10n/app_lang.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_modal.dart';
import '../../core/ui/language_toggle.dart';
import '../../core/validation/form_validators.dart';
import 'widgets/biometric_lock_card.dart';
import 'widgets/login_error_mapper.dart';
import 'widgets/login_form_card.dart';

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
  LoginError? _error;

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

  Future<void> _submit() async {
    setState(() => _submittedOnce = true);
    if (!_formKey.currentState!.validate()) return;
    final repo = ref.read(authRepositoryProvider);

    if (repo == null) {
      setState(
        () => _error = const LoginError(LoginErrorType.firebaseUnavailable),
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
        setState(() => _error = classifyLoginAuthError(e));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    final repo = ref.read(authRepositoryProvider);

    if (repo == null) {
      setState(
        () => _error = const LoginError(LoginErrorType.firebaseUnavailable),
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
        setState(() => _error = classifyLoginAuthError(e));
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
          () => _error = const LoginError(LoginErrorType.biometricFailed),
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
    final currentUser = ref.watch(currentUserProvider).valueOrNull;
    final biometric = ref.watch(biometricControllerProvider);
    final isBiometricLocked = biometric.isLockedFor(currentUser?.uid);
    final showDeletedBanner = ref.watch(authDeletedBannerProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final anyBusy = _busy || _googleBusy || _biometricBusy;
    final resolvedError = _error?.resolve(l10n);

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Align(
                alignment: Alignment.centerRight,
                child: LanguageToggle(key: Key('login_lang_switch')),
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                  child: ResponsiveContentContainer(
                    maxWidth: ScreenBreakpoints.authFormMaxWidth,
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
                        BiometricLockCard(
                          currentUser: currentUser,
                          biometric: biometric,
                          l10n: l10n,
                          resolvedError: resolvedError,
                          biometricBusy: _biometricBusy,
                          anyBusy: anyBusy,
                          onUnlock: _unlockWithBiometrics,
                          onSwitchAccount: () => signOutAll(ref),
                        )
                      else
                        LoginFormCard(
                          formKey: _formKey,
                          emailCtrl: _emailCtrl,
                          passwordCtrl: _passwordCtrl,
                          firstNameCtrl: _firstNameCtrl,
                          lastNameCtrl: _lastNameCtrl,
                          phoneCtrl: _phoneCtrl,
                          isRegister: _isRegister,
                          obscurePassword: _obscurePassword,
                          submittedOnce: _submittedOnce,
                          busy: _busy,
                          googleBusy: _googleBusy,
                          anyBusy: anyBusy,
                          resolvedError: resolvedError,
                          onEmailChanged: () {
                            if (!_isRegister) setState(() {});
                          },
                          onTogglePasswordVisibility: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          onSubmit: _submit,
                          onGoogleSignIn: _signInWithGoogle,
                          onToggleRegisterMode: () => setState(() {
                            _isRegister = !_isRegister;
                            _submittedOnce = false;
                            _error = null;
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
