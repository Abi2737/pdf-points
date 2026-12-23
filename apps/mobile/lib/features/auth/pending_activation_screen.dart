import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_lang.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_modal.dart';
import '../../core/validation/form_validators.dart';
import '../../domain/models/camp_models.dart';
import 'widgets/pending_banners.dart';
import 'widgets/pending_blocked_view.dart';
import 'widgets/pending_deactivated_view.dart';
import 'widgets/pending_error_mapper.dart';
import 'widgets/pending_profile_form_card.dart';
import 'widgets/pending_step1_form.dart';
import 'widgets/pending_waiting_card.dart';
import 'widgets/verification_stepper.dart';

/// Modern Alpine Glass Crisp onboarding & verification gate for unverified (`active == false`)
/// or blocked (`blocked == true`) accounts.
///
/// 2-Step anti-spam verification flow:
/// 1. New account starts with `requestedCampId == null` (invisible to mobile Admins/Managers).
///    Instructor verifies/completes their Name & Phone and enters an active camp invite code.
/// 2. Once a valid non-expired `campInvites/{code}` is submitted, `users/{uid}` stores
///    `requestedCampId`, `requestedCampName`, `requestedJoinCode`, `requestedAt`.
///    - Approve -> auto-unlocks this screen.
///    - Reject -> keeps account & personal details intact, shows rejected banner on Step 2.
///    - Block (Admin) -> sets `blocked: true`, shows Instructors-Only restricted view.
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
  bool _obscureInviteCode = true;
  bool _profileSubmittedOnce = false;
  bool _busyCode = false;
  bool _busyProfile = false;
  PendingError? _errorCode;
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
    _firstNameCtrl.text = FormValidators.normalizeName(user.firstName);
    _lastNameCtrl.text = FormValidators.normalizeName(user.lastName);
    _phoneCtrl.text = user.phone ?? '';
    if (user.requestedJoinCode != null && _codeCtrl.text.isEmpty) {
      _codeCtrl.text = user.requestedJoinCode!;
    }
  }

  void _revalidateVisibleFieldErrors() =>
      revalidateErroredFormFields(_profileFormKey);

  Future<void> _submitCampCode() async {
    final l10n = ref.read(l10nProvider);
    final user = ref.read(currentUserProvider).valueOrNull;
    final code = _codeCtrl.text.trim();
    if (user == null || user.blocked) return;

    setState(() => _profileSubmittedOnce = true);
    final profileOk = _profileFormKey.currentState?.validate() ?? true;
    if (!profileOk) {
      setState(() => _errorCode = PendingError.incompleteProfile);
      return;
    }

    if (code.isEmpty) {
      setState(() => _errorCode = PendingError.emptyCode);
      return;
    }

    setState(() {
      _busyCode = true;
      _errorCode = null;
    });

    try {
      final result = await ref
          .read(campRepositoryProvider)
          .submitCampVerificationRequest(
            joinCode: code,
            user: user,
            firstName: FormValidators.normalizeName(_firstNameCtrl.text),
            lastName: FormValidators.normalizeName(_lastNameCtrl.text),
            phone: FormValidators.normalizePhone(_phoneCtrl.text),
          );
      if (mounted) {
        setState(() {
          _changingCode = false;
          _errorCode = null;
        });
        if (result.autoApproved) {
          ref.read(activeCampIdProvider.notifier).state = result.campId;
          await persistActiveCampId(result.campId);
          if (!mounted) return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              result.autoApproved
                  ? l10n.pendingDirectEnrolledSnack(result.campName)
                  : l10n.pendingRequestSent(result.campName),
            ),
          ),
        );
      }
    } on FormatException catch (e) {
      if (mounted) {
        setState(() => _errorCode = classifyPendingFormatException(e));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _errorCode = PendingError.submitFailed);
      }
    } finally {
      if (mounted) setState(() => _busyCode = false);
    }
  }

  Future<void> _saveProfile() async {
    final l10n = ref.read(l10nProvider);
    final repo = ref.read(authRepositoryProvider);
    if (repo == null) return;
    setState(() => _profileSubmittedOnce = true);
    if (!(_profileFormKey.currentState?.validate() ?? false)) {
      return;
    }
    final first = FormValidators.normalizeName(_firstNameCtrl.text);
    final last = FormValidators.normalizeName(_lastNameCtrl.text);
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
        setState(() {
          _profileSavedNotice = true;
          if (_errorCode == PendingError.incompleteProfile) {
            _errorCode = null;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(l10n.pendingDetailsSaved),
          ),
        );
      }
    } on FormatException catch (e) {
      if (mounted) {
        final msg = e.message == 'PHONE_ALREADY_IN_USE'
            ? l10n.pendingErrPhoneInUse
            : l10n.pendingErrSaveProfileFailed;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, content: Text(msg)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(l10n.pendingErrSaveProfileFailed),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busyProfile = false);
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
    final user = ref.watch(currentUserProvider).valueOrNull;
    final muted = AppTheme.mutedText(context);

    if (user != null) {
      _seedProfileControllers(user);
    }

    final isBlocked = user?.blocked ?? false;
    final isDeactivated = !isBlocked && (user?.deactivated ?? false);
    final hasRequestedCamp = user?.hasPendingCampRequest ?? false;
    final showCodeForm = !hasRequestedCamp || _changingCode;
    final requestedCampDisplay =
        (user?.requestedCampName?.trim().isNotEmpty ?? false)
            ? user!.requestedCampName!.trim()
            : '';
    final rejectedCampDisplay = user?.rejectedCampName?.trim();
    final showRejectedBanner =
        !isBlocked &&
        !isDeactivated &&
        !hasRequestedCamp &&
        (rejectedCampDisplay?.isNotEmpty ?? false);
    final resolvedError =
        _errorCode != null ? resolvePendingError(_errorCode!, l10n) : null;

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
                  PendingTopBar(l10n: l10n),
                  const SizedBox(height: 16),

                  if (isBlocked) ...[
                    PendingBlockedView(l10n: l10n),
                    const SizedBox(height: 16),
                  ] else if (isDeactivated) ...[
                    PendingDeactivatedView(l10n: l10n),
                    const SizedBox(height: 16),
                  ] else ...[
                    PendingHeroCard(
                      firstName: user?.firstName,
                      hasRequestedCamp: hasRequestedCamp,
                      l10n: l10n,
                    ),
                    const SizedBox(height: 12),
                    PendingInstructorsNotice(l10n: l10n),
                    if (showRejectedBanner) ...[
                      const SizedBox(height: 12),
                      PendingRejectedBanner(
                        rejectedCampName: rejectedCampDisplay!,
                        l10n: l10n,
                      ),
                    ],
                    const SizedBox(height: 14),
                    if (showCodeForm)
                      PendingStep1Form(
                        codeCtrl: _codeCtrl,
                        changingCode: _changingCode,
                        obscureInviteCode: _obscureInviteCode,
                        busyCode: _busyCode,
                        resolvedError: resolvedError,
                        l10n: l10n,
                        onToggleCodeVisibility: () => setState(
                          () => _obscureInviteCode = !_obscureInviteCode,
                        ),
                        onSubmitCode: _submitCampCode,
                        onCancelChangeCode: () => setState(() {
                          _changingCode = false;
                          _errorCode = null;
                        }),
                      )
                    else
                      PendingWaitingCard(
                        requestedCampDisplay: requestedCampDisplay,
                        l10n: l10n,
                        onChangeCampCode: () => setState(() {
                          _changingCode = true;
                          _errorCode = null;
                        }),
                      ),
                    const SizedBox(height: 14),
                    PendingProfileFormCard(
                      formKey: _profileFormKey,
                      firstNameCtrl: _firstNameCtrl,
                      lastNameCtrl: _lastNameCtrl,
                      phoneCtrl: _phoneCtrl,
                      submittedOnce: _profileSubmittedOnce,
                      busyProfile: _busyProfile,
                      profileSavedNotice: _profileSavedNotice,
                      onSaveProfile: _saveProfile,
                    ),
                    const SizedBox(height: 14),
                  ],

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
                    icon: const Icon(
                      Icons.logout_rounded,
                      color: AppTheme.crimson,
                    ),
                    label: Text(
                      l10n.signOut,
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
