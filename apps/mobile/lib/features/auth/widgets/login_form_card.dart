import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validation/form_validators.dart';
import 'google_g_icon.dart';

class LoginFormCard extends ConsumerWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController emailCtrl;
  final TextEditingController passwordCtrl;
  final TextEditingController firstNameCtrl;
  final TextEditingController lastNameCtrl;
  final TextEditingController phoneCtrl;
  final bool isRegister;
  final bool obscurePassword;
  final bool submittedOnce;
  final bool busy;
  final bool googleBusy;
  final bool anyBusy;
  final String? resolvedError;
  final VoidCallback onEmailChanged;
  final VoidCallback onTogglePasswordVisibility;
  final VoidCallback onSubmit;
  final VoidCallback onGoogleSignIn;
  final VoidCallback onToggleRegisterMode;

  const LoginFormCard({
    super.key,
    required this.formKey,
    required this.emailCtrl,
    required this.passwordCtrl,
    required this.firstNameCtrl,
    required this.lastNameCtrl,
    required this.phoneCtrl,
    required this.isRegister,
    required this.obscurePassword,
    required this.submittedOnce,
    required this.busy,
    required this.googleBusy,
    required this.anyBusy,
    required this.resolvedError,
    required this.onEmailChanged,
    required this.onTogglePasswordVisibility,
    required this.onSubmit,
    required this.onGoogleSignIn,
    required this.onToggleRegisterMode,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = ref.watch(l10nProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = AppTheme.accentPrimary(context);
    final liveValidateMode = submittedOnce
        ? AutovalidateMode.always
        : AutovalidateMode.onUserInteraction;
    final identifierIsPhone =
        !isRegister && FormValidators.looksLikePhone(emailCtrl.text);

    return Container(
      decoration: AppTheme.cardDecoration(context),
      padding: const EdgeInsets.all(18),
      child: Form(
        key: formKey,
        autovalidateMode: AutovalidateMode.disabled,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isRegister) ...[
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('register_first_name_input'),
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
                      key: const Key('register_last_name_input'),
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
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('register_phone_input'),
                controller: phoneCtrl,
                autovalidateMode: liveValidateMode,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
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
            ],
            TextFormField(
              key: const Key('auth_email_input'),
              controller: emailCtrl,
              autovalidateMode: liveValidateMode,
              keyboardType:
                  isRegister ? TextInputType.emailAddress : TextInputType.text,
              textInputAction: TextInputAction.next,
              onChanged: (_) => onEmailChanged(),
              decoration: InputDecoration(
                labelText: isRegister ? l10n.email : l10n.emailOrPhone,
                hintText: isRegister ? l10n.emailHint : l10n.emailOrPhoneHint,
                prefixIcon: Icon(
                  identifierIsPhone
                      ? Icons.phone_outlined
                      : Icons.email_outlined,
                ),
                errorMaxLines: 2,
              ),
              validator: (v) => isRegister
                  ? FormValidators.validateEmail(
                      v,
                      l10n: ref.read(l10nProvider),
                    )
                  : FormValidators.validateLoginIdentifier(
                      v,
                      l10n: ref.read(l10nProvider),
                    ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('auth_password_input'),
              controller: passwordCtrl,
              autovalidateMode: liveValidateMode,
              obscureText: obscurePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => onSubmit(),
              decoration: InputDecoration(
                labelText: l10n.password,
                prefixIcon: const Icon(Icons.lock_outline),
                errorMaxLines: 2,
                suffixIcon: IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 19,
                  ),
                  onPressed: onTogglePasswordVisibility,
                ),
              ),
              validator: (v) => FormValidators.validatePassword(
                v,
                l10n: ref.read(l10nProvider),
              ),
            ),
            if (resolvedError != null) ...[
              const SizedBox(height: 12),
              Container(
                key: const Key('login_error_banner'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.crimson.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppTheme.crimson.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  resolvedError!,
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
              onPressed: anyBusy ? null : onSubmit,
              child: busy
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppTheme.onAccentPrimary(context),
                      ),
                    )
                  : Text(
                      isRegister ? l10n.register : l10n.signIn,
                    ),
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
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      l10n.orDivider,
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
            OutlinedButton(
              key: const Key('google_sign_in_btn'),
              onPressed: anyBusy ? null : onGoogleSignIn,
              style: OutlinedButton.styleFrom(
                backgroundColor:
                    isDark ? AppTheme.darkCanvas : AppTheme.snowCanvas,
                foregroundColor: isDark ? Colors.white : AppTheme.inkDark,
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
              child: googleBusy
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
                        const GoogleGIcon(size: 19),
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
              onPressed: anyBusy ? null : onToggleRegisterMode,
              child: Text(
                isRegister ? l10n.switchToLogin : l10n.switchToRegister,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
