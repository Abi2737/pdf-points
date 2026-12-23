import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validation/form_validators.dart';

/// Editable Instructor Contact Details Card on the pending activation screen.
class PendingProfileFormCard extends ConsumerWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController firstNameCtrl;
  final TextEditingController lastNameCtrl;
  final TextEditingController phoneCtrl;
  final bool submittedOnce;
  final bool busyProfile;
  final bool profileSavedNotice;
  final VoidCallback onSaveProfile;

  const PendingProfileFormCard({
    super.key,
    required this.formKey,
    required this.firstNameCtrl,
    required this.lastNameCtrl,
    required this.phoneCtrl,
    required this.submittedOnce,
    required this.busyProfile,
    required this.profileSavedNotice,
    required this.onSaveProfile,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = ref.watch(l10nProvider);
    final primary = AppTheme.accentPrimary(context);
    final muted = AppTheme.mutedText(context);
    final liveValidateMode = submittedOnce
        ? AutovalidateMode.always
        : AutovalidateMode.onUserInteraction;

    return Container(
      decoration: AppTheme.cardDecoration(context),
      padding: const EdgeInsets.all(16),
      child: Form(
        key: formKey,
        autovalidateMode: AutovalidateMode.disabled,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.badge_outlined, color: primary, size: 19),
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
                if (profileSavedNotice)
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
                    controller: firstNameCtrl,
                    autovalidateMode: liveValidateMode,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l10n.firstName,
                      errorMaxLines: 2,
                    ),
                    validator: (v) => FormValidators.validatePersonName(
                      v,
                      isFirstName: true,
                      l10n: ref.read(l10nProvider),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    key: const Key('pending_last_name_input'),
                    controller: lastNameCtrl,
                    autovalidateMode: liveValidateMode,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l10n.lastName,
                      errorMaxLines: 2,
                    ),
                    validator: (v) => FormValidators.validatePersonName(
                      v,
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
              controller: phoneCtrl,
              autovalidateMode: liveValidateMode,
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
                required: true,
                l10n: ref.read(l10nProvider),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('save_pending_profile_btn'),
              onPressed: busyProfile ? null : onSaveProfile,
              icon: busyProfile
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined, size: 17),
              label: Text(l10n.pendingSaveDetails),
            ),
          ],
        ),
      ),
    );
  }
}
