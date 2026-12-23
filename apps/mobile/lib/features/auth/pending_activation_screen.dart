import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_modal.dart';
import '../../core/validation/form_validators.dart';
import '../../domain/models/camp_models.dart';
import '../../l10n/generated/app_localizations.dart';

enum _PendingError {
  incompleteProfile,
  emptyCode,
  expiredCode,
  phoneAlreadyInUse,
  invalidCode,
  accountBlocked,
  submitFailed,
}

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
  _PendingError? _errorCode;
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

  String _resolveError(_PendingError error, AppLocalizations l10n) {
    switch (error) {
      case _PendingError.incompleteProfile:
        return l10n.pendingErrIncompleteProfile;
      case _PendingError.emptyCode:
        return l10n.pendingErrEmptyCode;
      case _PendingError.expiredCode:
        return l10n.pendingErrExpiredCode;
      case _PendingError.phoneAlreadyInUse:
        return l10n.pendingErrPhoneInUse;
      case _PendingError.invalidCode:
        return l10n.pendingErrInvalidCode;
      case _PendingError.accountBlocked:
        return l10n.pendingErrAccountBlocked;
      case _PendingError.submitFailed:
        return l10n.pendingErrSubmitFailed;
    }
  }

  Future<void> _submitCampCode() async {
    final l10n = ref.read(l10nProvider);
    final user = ref.read(currentUserProvider).valueOrNull;
    final code = _codeCtrl.text.trim();
    if (user == null || user.blocked) return;

    setState(() => _profileSubmittedOnce = true);
    final profileOk = _profileFormKey.currentState?.validate() ?? true;
    if (!profileOk) {
      setState(() => _errorCode = _PendingError.incompleteProfile);
      return;
    }

    if (code.isEmpty) {
      setState(() => _errorCode = _PendingError.emptyCode);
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
        setState(() {
          if (e.message == 'EXPIRED_CODE') {
            _errorCode = _PendingError.expiredCode;
          } else if (e.message == 'PHONE_ALREADY_IN_USE') {
            _errorCode = _PendingError.phoneAlreadyInUse;
          } else if (e.message == 'ACCOUNT_BLOCKED') {
            _errorCode = _PendingError.accountBlocked;
          } else {
            _errorCode = _PendingError.invalidCode;
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _errorCode = _PendingError.submitFailed);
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
          if (_errorCode == _PendingError.incompleteProfile) {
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
    final lang = ref.watch(appLangProvider);
    final isRo = lang == AppLang.ro;
    final user = ref.watch(currentUserProvider).valueOrNull;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = AppTheme.accentPrimary(context);
    final onPrimary = AppTheme.onAccentPrimary(context);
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
        _errorCode != null ? _resolveError(_errorCode!, l10n) : null;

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
                              l10n.appTitle,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                letterSpacing: -0.2,
                              ),
                            ),
                            Text(
                              l10n.pendingVerificationSubtitle,
                              style: TextStyle(fontSize: 11.5, color: muted),
                            ),
                          ],
                        ),
                      ),
                      SegmentedButton<AppLang>(
                        key: const Key('pending_lang_switch'),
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

                  if (isBlocked) ...[
                    // Dedicated Restricted View for Blocked (non-instructor) accounts
                    Container(
                      key: const Key('pending_blocked_card'),
                      decoration: AppTheme.cardDecoration(
                        context,
                        borderColor: AppTheme.crimson.withValues(alpha: 0.45),
                        borderWidth: 1.25,
                      ),
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: AppTheme.crimson.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.block_rounded,
                              color: AppTheme.crimson,
                              size: 30,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.crimson.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              l10n.pendingBlockedTitle.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.crimson,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            l10n.pendingBlockedHeadline,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.pendingBlockedBody,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: muted,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ] else if (isDeactivated) ...[
                    // Dedicated Amber View for Admin-deactivated accounts (cannot self-reactivate via camp code)
                    Container(
                      key: const Key('pending_deactivated_card'),
                      decoration: AppTheme.cardDecoration(
                        context,
                        borderColor: AppTheme.amber.withValues(alpha: 0.50),
                        borderWidth: 1.25,
                      ),
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: AppTheme.amber.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.warning_amber_rounded,
                              color: AppTheme.amber,
                              size: 32,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.amber.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              l10n.pendingDeactivatedTitle.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.amber,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            l10n.pendingDeactivatedHeadline,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.pendingDeactivatedBody,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: muted,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ] else ...[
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
                                      .withValues(
                                          alpha: hasRequestedCamp ? 0.24 : 0.16),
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
                                          ? l10n.pendingBadgeWaiting
                                          : l10n.pendingBadgeUnverified,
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
                            user?.firstName.isNotEmpty == true
                                ? l10n.pendingGreeting(user!.firstName)
                                : l10n.pendingGreetingFallback,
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
                                ? l10n.pendingHeroWaitingSubtitle
                                : l10n.pendingHeroCodeSubtitle,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.86),
                              fontSize: 13,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _VerificationStepper(
                            hasSubmittedCampCode: hasRequestedCamp,
                            l10n: l10n,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Subtle Instructors-Only Banner
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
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

                    // Rejected Request Banner (when request was rejected while keeping profile intact)
                    if (showRejectedBanner) ...[
                      const SizedBox(height: 12),
                      Container(
                        key: const Key('pending_rejected_banner'),
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: AppTheme.amber.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusControl,
                          ),
                          border: Border.all(
                            color: AppTheme.amber.withValues(alpha: 0.48),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 1),
                              child: Icon(
                                Icons.info_outline_rounded,
                                color: AppTheme.amber,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.pendingRejectedTitle(
                                      rejectedCampDisplay!,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    l10n.pendingRejectedBody,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: muted,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _changingCode
                                            ? l10n.pendingChangeCodeTitle
                                            : l10n.pendingStep2Title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                      ),
                                      Text(
                                        l10n.pendingStep2Subtitle,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: muted,
                                        ),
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
                              obscureText: _obscureInviteCode,
                              enableSuggestions: false,
                              autocorrect: false,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submitCampCode(),
                              decoration: InputDecoration(
                                labelText: l10n.pendingCampCodeLabel,
                                prefixIcon: const Icon(Icons.qr_code_2_rounded),
                                suffixIcon: IconButton(
                                  key: const Key(
                                    'toggle_pending_code_visibility',
                                  ),
                                  tooltip: _obscureInviteCode
                                      ? l10n.showCodeTooltip
                                      : l10n.hideCodeTooltip,
                                  icon: Icon(
                                    _obscureInviteCode
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 20,
                                    color: muted,
                                  ),
                                  onPressed: () => setState(
                                    () => _obscureInviteCode =
                                        !_obscureInviteCode,
                                  ),
                                ),
                              ),
                            ),
                            if (resolvedError != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                key: const Key('pending_error_banner'),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppTheme.crimson.withValues(
                                    alpha: 0.10,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppTheme.crimson.withValues(
                                      alpha: 0.35,
                                    ),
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
                                        resolvedError,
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
                              label: Text(l10n.pendingSubmitRequest),
                            ),
                            if (_changingCode) ...[
                              const SizedBox(height: 6),
                              TextButton(
                                onPressed: _busyCode
                                    ? null
                                    : () => setState(() {
                                          _changingCode = false;
                                          _errorCode = null;
                                        }),
                                child: Text(l10n.cancel),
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
                                    color: AppTheme.amber.withValues(
                                      alpha: 0.16,
                                    ),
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        l10n.pendingWaitingTitle,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15.5,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        l10n.pendingWaitingSubtitle,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: muted,
                                        ),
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          l10n.pendingRequestedCampLabel,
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
                              l10n.pendingAutoUnlockNote,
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
                                  _errorCode = null;
                                });
                              },
                              icon: const Icon(Icons.edit_rounded, size: 17),
                              label: Text(l10n.pendingChangeCampCode),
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
                                    l10n.pendingDetailsTitle,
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
                                      color: AppTheme.emerald.withValues(
                                        alpha: 0.14,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      l10n.pendingSavedShort,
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
                              l10n.pendingDetailsSubtitle,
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
                                    key: const Key('pending_last_name_input'),
                                    controller: _lastNameCtrl,
                                    autovalidateMode: _profileSubmittedOnce
                                        ? AutovalidateMode.always
                                        : AutovalidateMode.onUserInteraction,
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
                            const SizedBox(height: 10),
                            TextFormField(
                              key: const Key('pending_phone_input'),
                              controller: _phoneCtrl,
                              autovalidateMode: _profileSubmittedOnce
                                  ? AutovalidateMode.always
                                  : AutovalidateMode.onUserInteraction,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.done,
                              decoration: InputDecoration(
                                labelText: l10n.phoneRequired,
                                hintText: l10n.phoneHint,
                                prefixIcon: const Icon(Icons.phone_outlined),
                                errorMaxLines: 2,
                              ),
                              validator: (v) => FormValidators.validatePhone(
                                v,
                                isRo: isRo,
                                required: true,
                                l10n: ref.read(l10nProvider),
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
                              label: Text(l10n.pendingSaveDetails),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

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

class _VerificationStepper extends StatelessWidget {
  final bool hasSubmittedCampCode;
  final AppLocalizations l10n;

  const _VerificationStepper({
    required this.hasSubmittedCampCode,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StepDot(
          done: true,
          active: false,
          index: '1',
          label: l10n.pendingStepAccount,
        ),
        const _StepLine(filled: true),
        _StepDot(
          done: hasSubmittedCampCode,
          active: !hasSubmittedCampCode,
          index: '2',
          label: l10n.pendingStepCampCode,
        ),
        _StepLine(filled: hasSubmittedCampCode),
        _StepDot(
          done: false,
          active: hasSubmittedCampCode,
          isPendingAmber: hasSubmittedCampCode,
          index: '3',
          label: l10n.pendingStepApproval,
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
