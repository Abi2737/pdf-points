import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Modern Hero Progress Card with 3-Step Visual Stepper.
class PendingHeroCard extends StatelessWidget {
  final String? firstName;
  final bool hasRequestedCamp;
  final AppLocalizations l10n;

  const PendingHeroCard({
    super.key,
    required this.firstName,
    required this.hasRequestedCamp,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        gradient: isDark ? AppTheme.darkHeaderGradient : AppTheme.headerGradient,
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
                  color: (hasRequestedCamp ? AppTheme.amber : Colors.white)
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
            firstName?.isNotEmpty == true
                ? l10n.pendingGreeting(firstName!)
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
          VerificationStepper(
            hasSubmittedCampCode: hasRequestedCamp,
            l10n: l10n,
          ),
        ],
      ),
    );
  }
}

class VerificationStepper extends StatelessWidget {
  final bool hasSubmittedCampCode;
  final AppLocalizations l10n;

  const VerificationStepper({
    super.key,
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
