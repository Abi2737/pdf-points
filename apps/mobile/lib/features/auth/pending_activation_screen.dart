import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/validation/form_validators.dart';
import '../../domain/models/camp_models.dart';

/// Modern Alpine Glass Crisp onboarding & verification gate for newly registered accounts (`active == false`).
///
/// 2-Step anti-spam verification flow:
/// 1. New account starts with `requestedCampId == null` (invisible to mobile Admins/Managers).
///    Instructor verifies/completes their Name & Phone and enters an active camp invite code.
/// 2. Once a valid non-expired `campInvites/{code}` is submitted, `users/{uid}` stores
///    `requestedCampId`, `requestedCampName`, `requestedJoinCode`, `requestedAt`.
///    The Camp Manager / Admin sees the request live and can Approve (auto-unlocks this screen)
///    or Delete (auto-signs out and shows an explanatory banner on LoginScreen).
class PendingActivationScreen extends ConsumerStatefulWidget {
  const PendingActivationScreen({super.key});

  @override
  ConsumerState<PendingActivationScreen> createState() =>
      _PendingActivationScreenState();
}

class _PendingActivationScreenState
    extends ConsumerState<PendingActivationScreen> {
  final _profileFormKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  String? _seededUid;
  bool _changingCode = false;
  bool _profileSubmittedOnce = false;
  bool _busyCode = false;
  bool _busyProfile = false;
  String? _error;
  bool _profileSavedNotice = false;

  @override
  void dispose() {
    _codeCtrl.dispose();
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _seedProfileControllers(AppUser user) {
    if (_seededUid == user.uid) return;
    _seededUid = user.uid;
    _firstNameCtrl.text = FormValidators.capitalizeName(user.firstName);
    _lastNameCtrl.text = FormValidators.capitalizeName(user.lastName);
    _phoneCtrl.text = user.phone ?? '';
    if (user.requestedJoinCode != null && _codeCtrl.text.isEmpty) {
      _codeCtrl.text = user.requestedJoinCode!;
    }
  }

  Future<void> _submitCampCode() async {
    final s = ref.read(stringsProvider);
    final user = ref.read(currentUserProvider).valueOrNull;
    final code = _codeCtrl.text.trim();
    if (user == null) return;

    setState(() => _profileSubmittedOnce = true);
    final profileOk = _profileFormKey.currentState?.validate() ?? true;
    if (!profileOk) {
      setState(() {
        _error = s.isRo
            ? 'Completează mai întâi Prenumele, Numele (cu literă mare) și Telefonul în secțiunea de mai jos.'
            : 'Please complete your First Name, Last Name (capitalized), and Phone below first.';
      });
      return;
    }

    if (code.isEmpty) {
      setState(() {
        _error = s.isRo
            ? 'Introdu codul de tabără primit de la responsabil.'
            : 'Please enter the camp code received from the organizer.';
      });
      return;
    }

    setState(() {
      _busyCode = true;
      _error = null;
    });

    try {
      final result = await ref
          .read(campRepositoryProvider)
          .submitCampVerificationRequest(
            joinCode: code,
            user: user,
            firstName: FormValidators.capitalizeName(_firstNameCtrl.text),
            lastName: FormValidators.capitalizeName(_lastNameCtrl.text),
            phone: FormValidators.normalizePhone(_phoneCtrl.text),
          );
      if (mounted) {
        setState(() {
          _changingCode = false;
          _error = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              s.isRo
                  ? 'Cererea a fost trimisă pentru ${result.campName} ✓'
                  : 'Verification request sent for ${result.campName} ✓',
            ),
          ),
        );
      }
    } on FormatException catch (e) {
      if (mounted) {
        setState(() {
          if (e.message == 'EXPIRED_CODE') {
            _error = s.isRo
                ? 'Acest cod de tabără a expirat. Cere un cod activ de la responsabilul taberei.'
                : 'This camp code has expired. Ask the camp manager for an active code.';
          } else if (e.message == 'PHONE_ALREADY_IN_USE') {
            _error = s.isRo
                ? 'Acest număr de telefon este deja folosit de un alt cont.'
                : 'This phone number is already linked to another account.';
          } else {
            _error = s.isRo
                ? 'Cod de tabără invalid. Verifică literele și cifrele primite pe WhatsApp.'
                : 'Invalid camp code. Please double-check the code received from the organizer.';
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = s.isRo
              ? 'Nu am putut trimite cererea. Verifică codul sau conexiunea la internet.'
              : 'Could not submit request. Please check the code or your internet connection.';
        });
      }
    } finally {
      if (mounted) setState(() => _busyCode = false);
    }
  }

  Future<void> _saveProfile() async {
    final s = ref.read(stringsProvider);
    final repo = ref.read(authRepositoryProvider);
    if (repo == null) return;
    setState(() => _profileSubmittedOnce = true);
    if (!(_profileFormKey.currentState?.validate() ?? false)) {
      return;
    }
    final first = FormValidators.capitalizeName(_firstNameCtrl.text);
    final last = FormValidators.capitalizeName(_lastNameCtrl.text);
    final phone = FormValidators.normalizePhone(_phoneCtrl.text);

    setState(() {
      _busyProfile = true;
      _profileSavedNotice = false;
    });
    try {
      await repo.updateSelfProfile(
        firstName: first,
        lastName: last,
        phone: phone,
      );
      if (mounted) {
        setState(() => _profileSavedNotice = true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              s.isRo ? 'Datele de profil au fost salvate ✓' : 'Profile details saved ✓',
            ),
          ),
        );
      }
    } on FormatException catch (e) {
      if (mounted) {
        final msg = e.message == 'PHONE_ALREADY_IN_USE'
            ? (s.isRo
                ? 'Acest număr de telefon este deja folosit de un alt cont.'
                : 'This phone number is already linked to another account.')
            : e.message;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, content: Text(msg)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, content: Text('$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busyProfile = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final lang = ref.watch(appLangProvider);
    final user = ref.watch(currentUserProvider).valueOrNull;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = AppTheme.accentPrimary(context);
    final onPrimary = AppTheme.onAccentPrimary(context);
    final muted = AppTheme.mutedText(context);

    if (user != null) {
      _seedProfileControllers(user);
    }

    final hasRequestedCamp = user?.hasPendingCampRequest ?? false;
    final showCodeForm = !hasRequestedCamp || _changingCode;
    final requestedCampDisplay = (user?.requestedCampName?.trim().isNotEmpty ?? false)
        ? user!.requestedCampName!.trim()
        : (user?.requestedJoinCode ?? '');

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Utility Row (Brand mark + Language switch)
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          gradient: isDark
                              ? AppTheme.darkHeaderGradient
                              : AppTheme.headerGradient,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.all(7),
                        child: Image.asset(
                          'assets/images/logo.png',
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.downhill_skiing_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.appTitle,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                letterSpacing: -0.2,
                              ),
                            ),
                            Text(
                              s.isRo
                                  ? 'Verificare cont instructor'
                                  : 'Instructor Verification',
                              style: TextStyle(fontSize: 11.5, color: muted),
                            ),
                          ],
                        ),
                      ),
                      SegmentedButton<AppLang>(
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
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Modern Hero Progress Card with 3-Step Visual Stepper
                  Container(
                    decoration: BoxDecoration(
                      gradient: isDark
                          ? AppTheme.darkHeaderGradient
                          : AppTheme.headerGradient,
                      borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                      boxShadow: AppTheme.cardShadows(context),
                    ),
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: (hasRequestedCamp
                                        ? AppTheme.amber
                                        : Colors.white)
                                    .withValues(alpha: hasRequestedCamp ? 0.24 : 0.16),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    hasRequestedCamp
                                        ? Icons.hourglass_top_rounded
                                        : Icons.verified_user_outlined,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    hasRequestedCamp
                                        ? (s.isRo
                                            ? 'ÎN AȘTEPTARE APROBARE'
                                            : 'AWAITING APPROVAL')
                                        : (s.isRo
                                            ? 'CONT NEVERIFICAT'
                                            : 'UNVERIFIED ACCOUNT'),
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          s.isRo
                              ? 'Salut, ${user?.firstName.isNotEmpty == true ? user!.firstName : 'Instructor'}!'
                              : 'Hi, ${user?.firstName.isNotEmpty == true ? user!.firstName : 'Instructor'}!',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          hasRequestedCamp
                              ? (s.isRo
                                  ? 'Cererea ta este activă. De îndată ce responsabilul taberei o aprobă, aplicația se deschide automat.'
                                  : 'Your request is live. As soon as the camp manager approves it, the app unlocks automatically.')
                              : (s.isRo
                                  ? 'Pentru protecția datelor din tabere, introdu codul taberei ca responsabilul să îți poată confirma contul.'
                                  : 'To keep camp data private, enter your camp code so the camp manager can approve your account.'),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.86),
                            fontSize: 13,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _VerificationStepper(
                          hasSubmittedCampCode: hasRequestedCamp,
                          isRo: s.isRo,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Step 2 OR Step 3 Card
                  if (showCodeForm)
                    Container(
                      key: const Key('pending_code_form_card'),
                      decoration: AppTheme.cardDecoration(context),
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.key_rounded,
                                  color: primary,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _changingCode
                                          ? (s.isRo
                                              ? 'Schimbă codul taberei'
                                              : 'Change camp code')
                                          : (s.isRo
                                              ? 'Pasul 2 · Codul taberei'
                                              : 'Step 2 · Camp Code'),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                    Text(
                                      s.isRo
                                          ? 'Primești codul pe grupul de WhatsApp al taberei.'
                                          : 'Get the code from the camp WhatsApp group.',
                                      style: TextStyle(fontSize: 12, color: muted),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            key: const Key('camp_invite_code_input'),
                            controller: _codeCtrl,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submitCampCode(),
                            decoration: InputDecoration(
                              labelText: s.isRo
                                  ? 'Cod de tabără (ex. adulti-3-2027)'
                                  : 'Camp invite code (e.g. adulti-3-2027)',
                              prefixIcon: const Icon(Icons.qr_code_2_rounded),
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
                                  color: AppTheme.crimson.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: AppTheme.crimson,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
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
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            key: const Key('submit_camp_code_btn'),
                            onPressed: _busyCode ? null : _submitCampCode,
                            icon: _busyCode
                                ? SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: onPrimary,
                                    ),
                                  )
                                : const Icon(Icons.send_rounded, size: 18),
                            label: Text(
                              s.isRo
                                  ? 'Trimite cererea de verificare'
                                  : 'Submit Verification Request',
                            ),
                          ),
                          if (_changingCode) ...[
                            const SizedBox(height: 6),
                            TextButton(
                              onPressed: _busyCode
                                  ? null
                                  : () => setState(() {
                                        _changingCode = false;
                                        _error = null;
                                      }),
                              child: Text(s.cancel),
                            ),
                          ],
                        ],
                      ),
                    )
                  else
                    Container(
                      key: const Key('pending_waiting_card'),
                      decoration: AppTheme.cardDecoration(
                        context,
                        borderColor: AppTheme.amber.withValues(alpha: 0.45),
                        borderWidth: 1.25,
                      ),
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: AppTheme.amber.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: const Icon(
                                  Icons.hourglass_top_rounded,
                                  color: AppTheme.amber,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.isRo
                                          ? 'Cerere trimisă cu succes'
                                          : 'Request submitted',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15.5,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      s.isRo
                                          ? 'Așteaptă confirmarea responsabilului'
                                          : 'Waiting for camp manager approval',
                                      style: TextStyle(fontSize: 12, color: muted),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: 0.09),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.terrain_rounded,
                                  color: primary,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.isRo ? 'Tabără solicitată' : 'Requested camp',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: muted,
                                        ),
                                      ),
                                      Text(
                                        requestedCampDisplay,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          color: primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            s.isRo
                                ? 'Nu este nevoie să dai refresh — când responsabilul taberei sau administratorul îți aprobă contul, vei intra automat în tabără.'
                                : 'No need to refresh — once the camp manager or admin approves your account, you will enter the camp automatically.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: muted,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            key: const Key('change_camp_code_btn'),
                            onPressed: () {
                              setState(() {
                                _changingCode = true;
                                _error = null;
                              });
                            },
                            icon: const Icon(Icons.edit_rounded, size: 17),
                            label: Text(
                              s.isRo
                                  ? 'Schimbă codul taberei'
                                  : 'Change camp code',
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 14),

                  // Editable Instructor Contact Details Card
                  Container(
                    decoration: AppTheme.cardDecoration(context),
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _profileFormKey,
                      autovalidateMode: AutovalidateMode.disabled,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.badge_outlined,
                                color: primary,
                                size: 19,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  s.isRo
                                      ? 'Datele tale (obligatorii pt aprobare)'
                                      : 'Your Details (required for approval)',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              if (_profileSavedNotice)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.emerald.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    s.isRo ? 'Salvat ✓' : 'Saved ✓',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.emerald,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.isRo
                                ? 'Responsabilul taberei vede numele și telefonul când aprobă cererea.'
                                : 'Camp managers see your name and phone when reviewing your request.',
                            style: TextStyle(fontSize: 11.5, color: muted),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: TextFormField(
                                  key: const Key('pending_first_name_input'),
                                  controller: _firstNameCtrl,
                                  autovalidateMode: _profileSubmittedOnce
                                      ? AutovalidateMode.always
                                      : AutovalidateMode.onUserInteraction,
                                  textCapitalization: TextCapitalization.words,
                                  inputFormatters: const [
                                    CapitalizeWordsInputFormatter(),
                                  ],
                                  textInputAction: TextInputAction.next,
                                  onChanged: (_) => setState(() {}),
                                  decoration: InputDecoration(
                                    labelText: s.firstName,
                                    errorMaxLines: 2,
                                    suffixIcon: _firstNameCtrl.text
                                                .trim()
                                                .isNotEmpty &&
                                            FormValidators.validatePersonName(
                                                  _firstNameCtrl.text,
                                                  isRo: s.isRo,
                                                  isFirstName: true,
                                                ) ==
                                                null
                                        ? const Icon(
                                            Icons.check_circle_rounded,
                                            color: AppTheme.emerald,
                                            size: 18,
                                          )
                                        : null,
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
                                  key: const Key('pending_last_name_input'),
                                  controller: _lastNameCtrl,
                                  autovalidateMode: _profileSubmittedOnce
                                      ? AutovalidateMode.always
                                      : AutovalidateMode.onUserInteraction,
                                  textCapitalization: TextCapitalization.words,
                                  inputFormatters: const [
                                    CapitalizeWordsInputFormatter(),
                                  ],
                                  textInputAction: TextInputAction.next,
                                  onChanged: (_) => setState(() {}),
                                  decoration: InputDecoration(
                                    labelText: s.lastName,
                                    errorMaxLines: 2,
                                    suffixIcon: _lastNameCtrl.text
                                                .trim()
                                                .isNotEmpty &&
                                            FormValidators.validatePersonName(
                                                  _lastNameCtrl.text,
                                                  isRo: s.isRo,
                                                  isFirstName: false,
                                                ) ==
                                                null
                                        ? const Icon(
                                            Icons.check_circle_rounded,
                                            color: AppTheme.emerald,
                                            size: 18,
                                          )
                                        : null,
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
                          const SizedBox(height: 10),
                          TextFormField(
                            key: const Key('pending_phone_input'),
                            controller: _phoneCtrl,
                            autovalidateMode: _profileSubmittedOnce
                                ? AutovalidateMode.always
                                : AutovalidateMode.onUserInteraction,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.done,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: s.isRo
                                  ? 'Telefon (obligatoriu)'
                                  : 'Phone (required)',
                              hintText: '07xx xxx xxx',
                              prefixIcon: const Icon(Icons.phone_outlined),
                              errorMaxLines: 2,
                              suffixIcon: _phoneCtrl.text.trim().isNotEmpty &&
                                      FormValidators.validatePhone(
                                            _phoneCtrl.text,
                                            isRo: s.isRo,
                                            required: true,
                                          ) ==
                                          null
                                  ? const Icon(
                                      Icons.check_circle_rounded,
                                      color: AppTheme.emerald,
                                      size: 18,
                                    )
                                  : null,
                            ),
                            validator: (v) => FormValidators.validatePhone(
                              v,
                              isRo: s.isRo,
                              required: true,
                            ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            key: const Key('save_pending_profile_btn'),
                            onPressed: _busyProfile ? null : _saveProfile,
                            icon: _busyProfile
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.save_outlined, size: 17),
                            label: Text(
                              s.isRo ? 'Salvează datele' : 'Save details',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Sign Out Footer
                  if (user != null)
                    Text(
                      user.email,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  const SizedBox(height: 4),
                  TextButton.icon(
                    key: const Key('pending_logout_btn'),
                    onPressed: (_busyCode || _busyProfile)
                        ? null
                        : () => signOutAll(ref),
                    icon: const Icon(Icons.logout_rounded, color: AppTheme.crimson),
                    label: Text(
                      s.logout,
                      style: const TextStyle(
                        color: AppTheme.crimson,
                        fontWeight: FontWeight.w700,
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

class _VerificationStepper extends StatelessWidget {
  final bool hasSubmittedCampCode;
  final bool isRo;

  const _VerificationStepper({
    required this.hasSubmittedCampCode,
    required this.isRo,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StepDot(
          done: true,
          active: false,
          index: '1',
          label: isRo ? 'Cont' : 'Account',
        ),
        _StepLine(filled: true),
        _StepDot(
          done: hasSubmittedCampCode,
          active: !hasSubmittedCampCode,
          index: '2',
          label: isRo ? 'Cod tabără' : 'Camp code',
        ),
        _StepLine(filled: hasSubmittedCampCode),
        _StepDot(
          done: false,
          active: hasSubmittedCampCode,
          isPendingAmber: hasSubmittedCampCode,
          index: '3',
          label: isRo ? 'Aprobare' : 'Approval',
        ),
      ],
    );
  }
}

class _StepLine extends StatelessWidget {
  final bool filled;

  const _StepLine({required this.filled});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 18),
        color: filled
            ? AppTheme.emerald.withValues(alpha: 0.9)
            : Colors.white.withValues(alpha: 0.24),
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  final bool done;
  final bool active;
  final bool isPendingAmber;
  final String index;
  final String label;

  const _StepDot({
    required this.done,
    required this.active,
    this.isPendingAmber = false,
    required this.index,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final Color bg;
    if (done) {
      bg = AppTheme.emerald;
    } else if (isPendingAmber) {
      bg = AppTheme.amber;
    } else if (active) {
      bg = Colors.white;
    } else {
      bg = Colors.white.withValues(alpha: 0.18);
    }

    final Color fg = (active && !isPendingAmber && !done)
        ? AppTheme.sprucePrimary
        : Colors.white;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: done
              ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
              : isPendingAmber
                  ? const Icon(
                      Icons.hourglass_top_rounded,
                      size: 14,
                      color: Colors.white,
                    )
                  : Text(
                      index,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: fg,
                      ),
                    ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: (active || done) ? FontWeight.w700 : FontWeight.w500,
            color: (active || done)
                ? Colors.white
                : Colors.white.withValues(alpha: 0.65),
          ),
        ),
      ],
    );
  }
}
