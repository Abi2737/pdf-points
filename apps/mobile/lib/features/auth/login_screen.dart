import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';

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

  bool _isRegister = false;
  bool _busy = false;
  bool _googleBusy = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    super.dispose();
  }

  String _friendlyAuthError(Object e, AppStrings s) {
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
    return msg.replaceFirst('Exception: ', '');
  }

  Future<void> _submit() async {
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
          firstName: _firstNameCtrl.text.trim(),
          lastName: _lastNameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
        );
      } else {
        await repo.signInWithEmail(
          email: _emailCtrl.text.trim(),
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

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final lang = ref.watch(appLangProvider);
    final showDeletedBanner = ref.watch(authDeletedBannerProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final anyBusy = _busy || _googleBusy;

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
                  Container(
                    decoration: AppTheme.cardDecoration(context),
                    padding: const EdgeInsets.all(18),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_isRegister) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _firstNameCtrl,
                                    textInputAction: TextInputAction.next,
                                    decoration:
                                        InputDecoration(labelText: s.firstName),
                                    validator: (v) =>
                                        (v == null || v.trim().isEmpty)
                                            ? '*'
                                            : null,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextFormField(
                                    controller: _lastNameCtrl,
                                    textInputAction: TextInputAction.next,
                                    decoration:
                                        InputDecoration(labelText: s.lastName),
                                    validator: (v) =>
                                        (v == null || v.trim().isEmpty)
                                            ? '*'
                                            : null,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextFormField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: s.email,
                              prefixIcon: const Icon(Icons.email_outlined),
                            ),
                            validator: (v) =>
                                (v == null || !v.contains('@')) ? '@' : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _passwordCtrl,
                            obscureText: true,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: s.password,
                              prefixIcon: const Icon(Icons.lock_outline),
                            ),
                            validator: (v) =>
                                (v == null || v.length < 6) ? '≥ 6' : null,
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
                            onPressed: anyBusy
                                ? null
                                : () => setState(() {
                                      _isRegister = !_isRegister;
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
