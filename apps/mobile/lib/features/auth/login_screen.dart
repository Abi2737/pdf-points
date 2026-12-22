import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/biometric_controller.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_avatar_image.dart';
import '../../core/validation/form_validators.dart';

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
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  String _friendlyAuthError(Object e, AppStrings s) {
    if (e is FormatException) {
      switch (e.message) {
        case 'PHONE_NOT_FOUND':
          return s.isRo
              ? 'Nu am găsit niciun cont asociat acestui număr de telefon. Verifică numărul sau autentifică-te cu emailul.'
              : 'No account found for this phone number. Check the number or sign in with email.';
        case 'PHONE_ALREADY_IN_USE':
          return s.isRo
              ? 'Acest număr de telefon este deja asociat unui alt cont.'
              : 'This phone number is already linked to another account.';
        case 'GOOGLE_ONLY_ACCOUNT':
          return s.isRo
              ? 'Acest cont a fost creat cu Google (fără parolă). Apasă „Continuă cu Google” mai jos.'
              : 'This account uses Google Sign-In (no password set). Tap "Continue with Google" below.';
      }
    }
    final msg = e.toString();
    if (msg.contains('unauthorized-domain')) {
      return s.isRo
          ? 'Domeniul curent nu este autorizat în Firebase Auth. Adaugă „abi2737.github.io” în Firebase Console → Authentication → Settings → Authorized domains.'
          : 'Current domain is not authorized in Firebase Auth. Add "abi2737.github.io" in Firebase Console → Authentication → Settings → Authorized domains.';
    }
    if (msg.contains('operation-not-allowed')) {
      return s.isRo
          ? 'Google Sign-In nu este activat încă în Firebase Console (Authentication → Sign-in method → Google).'
          : 'Google Sign-In is not enabled yet in Firebase Console (Authentication → Sign-in method → Google).';
    }
    if (msg.contains('email-already-in-use')) {
      return s.isRo
          ? 'Există deja un cont cu această adresă de email. Autentifică-te sau folosește „Continuă cu Google”.'
          : 'An account with this email already exists. Sign in or use "Continue with Google".';
    }
    if (msg.contains('invalid-credential') || msg.contains('wrong-password')) {
      return s.isRo
          ? 'Email/telefon sau parolă incorectă.'
          : 'Incorrect email/phone or password.';
    }
    return msg.replaceFirst('Exception: ', '');
  }

  Future<void> _submit() async {
    setState(() => _submittedOnce = true);
    if (!_formKey.currentState!.validate()) return;
    final repo = ref.read(authRepositoryProvider);
    final s = ref.read(stringsProvider);

    if (repo == null) {
      setState(() {
        _error = s.isRo
            ? 'Firebase nu este disponibil momentan. Verifică conexiunea și reîncearcă.'
            : 'Firebase is currently unavailable. Please check your connection and retry.';
      });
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
          firstName: FormValidators.capitalizeName(_firstNameCtrl.text),
          lastName: FormValidators.capitalizeName(_lastNameCtrl.text),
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
        setState(() => _error = _friendlyAuthError(e, s));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    final repo = ref.read(authRepositoryProvider);
    final s = ref.read(stringsProvider);

    if (repo == null) {
      setState(() {
        _error = s.isRo
            ? 'Firebase nu este disponibil momentan. Verifică conexiunea și reîncearcă.'
            : 'Firebase is currently unavailable. Please check your connection and retry.';
      });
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
        setState(() => _error = _friendlyAuthError(e, s));
      }
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  Future<void> _unlockWithBiometrics() async {
    final s = ref.read(stringsProvider);
    setState(() {
      _biometricBusy = true;
      _error = null;
    });
    try {
      final ok = await ref
          .read(biometricControllerProvider.notifier)
          .unlockWithBiometrics(
            reason: s.isRo
                ? 'Confirmă identitatea pentru a debloca PdF Points'
                : 'Authenticate to unlock PdF Points',
          );
      if (!ok && mounted) {
        setState(() {
          _error = s.isRo
              ? 'Verificarea biometrică a fost anulată sau nu a reușit. Încearcă din nou.'
              : 'Biometric verification was cancelled or failed. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _biometricBusy = false);
    }
  }

  Widget? _validCheckIcon(bool isValid) {
    if (!isValid) return null;
    return const Icon(
      Icons.check_circle_rounded,
      color: AppTheme.emerald,
      size: 18,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final lang = ref.watch(appLangProvider);
    final currentUser = ref.watch(currentUserProvider).valueOrNull;
    final biometric = ref.watch(biometricControllerProvider);
    final isBiometricLocked = biometric.isLockedFor(currentUser?.uid);
    final showDeletedBanner = ref.watch(authDeletedBannerProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final anyBusy = _busy || _googleBusy || _biometricBusy;
    final liveValidateMode = _submittedOnce
        ? AutovalidateMode.always
        : AutovalidateMode.onUserInteraction;

    final firstNameValid = _firstNameCtrl.text.trim().isNotEmpty &&
        FormValidators.validatePersonName(
              _firstNameCtrl.text,
              isRo: s.isRo,
              isFirstName: true,
            ) ==
            null;
    final lastNameValid = _lastNameCtrl.text.trim().isNotEmpty &&
        FormValidators.validatePersonName(
              _lastNameCtrl.text,
              isRo: s.isRo,
              isFirstName: false,
            ) ==
            null;
    final phoneValid = _phoneCtrl.text.trim().isNotEmpty &&
        FormValidators.validatePhone(
              _phoneCtrl.text,
              isRo: s.isRo,
              required: true,
            ) ==
            null;
    final identifierIsPhone =
        !_isRegister && FormValidators.looksLikePhone(_emailCtrl.text);
    final emailValid = _emailCtrl.text.trim().isNotEmpty &&
        (_isRegister
                ? FormValidators.validateEmail(_emailCtrl.text, isRo: s.isRo)
                : FormValidators.validateLoginIdentifier(
                    _emailCtrl.text,
                    isRo: s.isRo,
                  )) ==
            null;
    final passwordValid = _passwordCtrl.text.isNotEmpty &&
        FormValidators.validatePassword(_passwordCtrl.text, isRo: s.isRo) ==
            null;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: SegmentedButton<AppLang>(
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
                  const SizedBox(height: 12),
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
                    s.appTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.subtitleLogin,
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
                        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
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
                              s.isRo
                                  ? 'Cererea ta de activare a fost ștearsă de un responsabil sau administrator. Te poți reconecta oricând cu un cod de tabără valid.'
                                  : 'Your activation request was removed by a camp manager or admin. You can sign in again anytime with a valid camp code.',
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
                              ref.read(authDeletedBannerProvider.notifier).state =
                                  false;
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
                                    (currentUser?.firstName.isNotEmpty == true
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
                            s.isRo
                                ? 'Bine ai revenit, ${currentUser?.firstName.isNotEmpty == true ? currentUser!.firstName : (biometric.cachedName ?? 'Instructor')}!'
                                : 'Welcome back, ${currentUser?.firstName.isNotEmpty == true ? currentUser!.firstName : (biometric.cachedName ?? 'Instructor')}!',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            currentUser?.email ?? biometric.cachedEmail ?? '',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.mutedText(context),
                            ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.crimson.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color:
                                      AppTheme.crimson.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                _error!,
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
                            onPressed: anyBusy ? null : _unlockWithBiometrics,
                            icon: _biometricBusy
                                ? SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: AppTheme.onAccentPrimary(context),
                                    ),
                                  )
                                : const Icon(Icons.fingerprint_rounded, size: 22),
                            label: Text(
                              s.isRo
                                  ? 'Deblochează cu Amprentă / Face ID'
                                  : 'Unlock with Fingerprint / Face ID',
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextButton.icon(
                            key: const Key('biometric_switch_account_btn'),
                            onPressed: anyBusy ? null : () => signOutAll(ref),
                            icon: const Icon(
                              Icons.switch_account_outlined,
                              size: 18,
                            ),
                            label: Text(
                              s.isRo
                                  ? 'Schimbă contul / Deconectare completă'
                                  : 'Switch account / Full sign out',
                            ),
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
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      key: const Key('register_first_name_input'),
                                      controller: _firstNameCtrl,
                                      autovalidateMode: liveValidateMode,
                                      textCapitalization: TextCapitalization.words,
                                      inputFormatters: const [
                                        CapitalizeWordsInputFormatter(),
                                      ],
                                      textInputAction: TextInputAction.next,
                                      onChanged: (_) => setState(() {}),
                                      decoration: InputDecoration(
                                        labelText: s.firstName,
                                        errorMaxLines: 2,
                                        suffixIcon: _validCheckIcon(firstNameValid),
                                      ),
                                      validator: (v) =>
                                          FormValidators.validatePersonName(
                                        v,
                                        isRo: s.isRo,
                                        isFirstName: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextFormField(
                                      key: const Key('register_last_name_input'),
                                      controller: _lastNameCtrl,
                                      autovalidateMode: liveValidateMode,
                                      textCapitalization: TextCapitalization.words,
                                      inputFormatters: const [
                                        CapitalizeWordsInputFormatter(),
                                      ],
                                      textInputAction: TextInputAction.next,
                                      onChanged: (_) => setState(() {}),
                                      decoration: InputDecoration(
                                        labelText: s.lastName,
                                        errorMaxLines: 2,
                                        suffixIcon: _validCheckIcon(lastNameValid),
                                      ),
                                      validator: (v) =>
                                          FormValidators.validatePersonName(
                                        v,
                                        isRo: s.isRo,
                                        isFirstName: false,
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
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  labelText: s.isRo
                                      ? 'Telefon (obligatoriu)'
                                      : 'Phone (required)',
                                  hintText: '07xx xxx xxx',
                                  prefixIcon: const Icon(Icons.phone_outlined),
                                  errorMaxLines: 2,
                                  suffixIcon: _validCheckIcon(phoneValid),
                                ),
                                validator: (v) => FormValidators.validatePhone(
                                  v,
                                  isRo: s.isRo,
                                  required: true,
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
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                labelText: _isRegister
                                    ? s.email
                                    : (s.isRo
                                        ? 'Email sau Telefon'
                                        : 'Email or Phone'),
                                hintText: _isRegister
                                    ? null
                                    : 'nume@email.ro / 07xx xxx xxx',
                                prefixIcon: Icon(
                                  identifierIsPhone
                                      ? Icons.phone_outlined
                                      : Icons.email_outlined,
                                ),
                                errorMaxLines: 2,
                                suffixIcon: _validCheckIcon(emailValid),
                              ),
                              validator: (v) => _isRegister
                                  ? FormValidators.validateEmail(v, isRo: s.isRo)
                                  : FormValidators.validateLoginIdentifier(
                                      v,
                                      isRo: s.isRo,
                                    ),
                            ),
                            const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('auth_password_input'),
                            controller: _passwordCtrl,
                            autovalidateMode: liveValidateMode,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            onChanged: (_) => setState(() {}),
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: s.password,
                              prefixIcon: const Icon(Icons.lock_outline),
                              errorMaxLines: 2,
                              suffixIcon: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_isRegister && passwordValid)
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: AppTheme.emerald,
                                      size: 18,
                                    ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      size: 19,
                                    ),
                                    onPressed: () => setState(
                                      () => _obscurePassword = !_obscurePassword,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            validator: (v) => FormValidators.validatePassword(
                              v,
                              isRo: s.isRo,
                            ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.crimson.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color:
                                      AppTheme.crimson.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                _error!,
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
                                      color: AppTheme.onAccentPrimary(context),
                                    ),
                                  )
                                : Text(_isRegister ? s.register : s.signIn),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Divider(
                                    color: AppTheme.subtleBorder(context),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12),
                                  child: Text(
                                    s.orDivider,
                                    style: theme.textTheme.bodySmall?.copyWith(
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
                          // Sign in with Google button directly below Sign In
                          OutlinedButton(
                            key: const Key('google_sign_in_btn'),
                            onPressed: anyBusy ? null : _signInWithGoogle,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: isDark
                                  ? AppTheme.darkCanvas
                                  : AppTheme.snowCanvas,
                              foregroundColor:
                                  isDark ? Colors.white : AppTheme.inkDark,
                              side: BorderSide(
                                color: AppTheme.subtleBorder(context),
                              ),
                              minimumSize: const Size(double.infinity, 48),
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
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const _GoogleGIcon(size: 19),
                                      const SizedBox(width: 10),
                                      Flexible(
                                        child: Text(
                                          s.continueWithGoogle,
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
                                  ? s.switchToLogin
                                  : s.switchToRegister,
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

    // Red (top-left to top-right)
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -math.pi * 0.80, math.pi * 0.56, false, paint);

    // Yellow (left)
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, math.pi * 0.80, math.pi * 0.42, false, paint);

    // Green (bottom)
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, math.pi * 0.24, math.pi * 0.58, false, paint);

    // Blue (right + horizontal bar)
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
