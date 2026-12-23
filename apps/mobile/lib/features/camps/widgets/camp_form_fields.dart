import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';

String slugifyCampName(String input) {
  const rep = {
    'ă': 'a',
    'â': 'a',
    'î': 'i',
    'ș': 's',
    'ş': 's',
    'ț': 't',
    'ţ': 't',
  };
  var out = input.toLowerCase();
  rep.forEach((k, v) => out = out.replaceAll(k, v));
  out = out.replaceAll(RegExp(r'[^a-z0-9]+'), '-');
  out = out.replaceAll(RegExp(r'^-+|-+$'), '');
  return out.isEmpty ? 'tabara' : out;
}

String campTypeDisplayLabel(CampType type, AppLocalizations l10n) {
  switch (type) {
    case CampType.adultSki:
      return l10n.campTypeAdultSki;
    case CampType.adultSnowboard:
      return l10n.campTypeSnowboard;
    case CampType.adultMixed:
      return l10n.campTypeAdultMixed;
    case CampType.adolescents:
      return l10n.campTypeAdolescents;
    case CampType.kids:
      return l10n.campTypeKids;
    case CampType.skiTouring:
      return l10n.campTypeSkiTouring;
  }
}

String campDetailTypeLabel(CampType type, AppLocalizations l10n) {
  switch (type) {
    case CampType.adultSki:
      return l10n.campTypeAdultSki;
    case CampType.adultSnowboard:
      return l10n.campTypeSnowboard;
    case CampType.adultMixed:
      return l10n.campTypeAdultMixed;
    case CampType.adolescents:
      return l10n.campTypeAdolescents;
    case CampType.kids:
      return l10n.campTypeKids;
    case CampType.skiTouring:
      return l10n.campTypeSkiTouringShort;
  }
}

class CampFormErrorBanner extends StatelessWidget {
  final String message;

  const CampFormErrorBanner({
    super.key,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.crimson.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        border: Border.all(
          color: AppTheme.crimson.withValues(alpha: 0.40),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: AppTheme.crimson,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.crimson,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CampInviteCodeField extends StatelessWidget {
  final Key fieldKey;
  final Key toggleKey;
  final Key clearKey;
  final TextEditingController controller;
  final bool obscureText;
  final String? errorText;
  final AppLocalizations l10n;
  final ValueChanged<String> onChanged;
  final VoidCallback onToggleObscure;
  final VoidCallback onClear;

  const CampInviteCodeField({
    super.key,
    required this.fieldKey,
    required this.toggleKey,
    required this.clearKey,
    required this.controller,
    required this.obscureText,
    required this.errorText,
    required this.l10n,
    required this.onChanged,
    required this.onToggleObscure,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: fieldKey,
      controller: controller,
      obscureText: obscureText,
      enableSuggestions: false,
      autocorrect: false,
      maxLength: 32,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: l10n.instructorInviteCodeLabel,
        helperText: l10n.inviteCodeHelperHint,
        helperMaxLines: 2,
        errorText: errorText,
        errorMaxLines: 2,
        prefixIcon: const Icon(Icons.key_rounded),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              key: toggleKey,
              tooltip:
                  obscureText ? l10n.showCodeTooltip : l10n.hideCodeTooltip,
              icon: Icon(
                obscureText
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 20,
                color: AppTheme.mutedText(context),
              ),
              onPressed: onToggleObscure,
            ),
            if (controller.text.isNotEmpty)
              IconButton(
                key: clearKey,
                tooltip: l10n.clear,
                icon: Icon(
                  Icons.cancel_rounded,
                  size: 19,
                  color: AppTheme.mutedText(context),
                ),
                onPressed: onClear,
              ),
          ],
        ),
      ),
    );
  }
}

class CampToggleCard extends StatelessWidget {
  final Key switchKey;
  final bool value;
  final String title;
  final String subtitle;
  final ValueChanged<bool> onChanged;

  const CampToggleCard({
    super.key,
    required this.switchKey,
    required this.value,
    required this.title,
    required this.subtitle,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppTheme.darkSurfaceAlt
            : AppTheme.snowCanvas,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        border: Border.all(
          color: AppTheme.subtleBorder(context),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: SwitchListTile(
          key: switchKey,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 2,
          ),
          value: value,
          onChanged: onChanged,
          title: Text(
            title,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: TextStyle(
              fontSize: 11.5,
              color: AppTheme.mutedText(context),
            ),
          ),
        ),
      ),
    );
  }
}
