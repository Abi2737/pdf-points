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
            ? 'Firebase nu este disponibil în acest mediu. Folosește Modul Demo de mai jos!'
            : 'Firebase is not initialized here. Use Demo Mode below!';
      });
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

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
            ? 'Firebase nu este disponibil în acest mediu. Folosește Modul Demo de mai jos!'
            : 'Firebase is not initialized here. Use Demo Mode below!';
      });
      return;
    }

    setState(() {
      _googleBusy = true;
      _error = null;
    });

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

  void _enterDemoMode() {
    ref.read(activeCampIdProvider.notifier).state = null;
    ref.read(isDemoModeProvider.notifier).state = true;
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final lang = ref.watch(appLangProvider);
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
                  const SizedBox(height: 10),
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: AppTheme.sprucePrimary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Image.asset(
                        'assets/images/logo.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.downhill_skiing_rounded,
                          color: Colors.white,
                          size: 40,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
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
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Prominent Sign in with Google button
                            OutlinedButton(
                              key: const Key('google_sign_in_btn'),
                              onPressed: anyBusy ? null : _signInWithGoogle,
                              style: OutlinedButton.styleFrom(
                                backgroundColor:
                                    isDark ? const Color(0xFF1E2D31) : Colors.white,
                                foregroundColor:
                                    isDark ? Colors.white : AppTheme.inkDark,
                                side: BorderSide(
                                  color: isDark
                                      ? const Color(0xFF395157)
                                      : const Color(0xFFC8D5DC),
                                ),
                                minimumSize: const Size(double.infinity, 50),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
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
                                        const _GoogleGIcon(size: 20),
                                        const SizedBox(width: 10),
                                        Flexible(
                                          child: Text(
                                            s.continueWithGoogle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              child: Row(
                                children: [
                                  const Expanded(child: Divider()),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    child: Text(
                                      s.orDivider,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.onSurfaceVariant,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const Expanded(child: Divider()),
                                ],
                              ),
                            ),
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
                                          (v == null || v.trim().isEmpty) ? '*' : null,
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
                                          (v == null || v.trim().isEmpty) ? '*' : null,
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
                                    color: AppTheme.crimson.withValues(alpha: 0.35),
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
                              onPressed: anyBusy ? null : _submit,
                              child: _busy
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(_isRegister ? s.register : s.signIn),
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
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    key: const Key('enter_demo_mode_btn'),
                    onPressed: anyBusy ? null : _enterDemoMode,
                    icon: const Icon(Icons.offline_bolt_outlined),
                    label: Text(s.enterDemoMode),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52),
                      side: BorderSide(
                        color: theme.colorScheme.primary,
                        width: 1.5,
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
