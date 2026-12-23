import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../validation/form_validators.dart';

/// Reusable First Name + Last Name row backed by [FormValidators.validatePersonName].
/// Shared across Register, Pending Profile, Edit Profile, and Add Student modals
/// so person-name validation rules and UX stay identical everywhere.
class PersonNameFieldsRow extends StatelessWidget {
  final TextEditingController firstNameController;
  final TextEditingController lastNameController;
  final AppLocalizations l10n;
  final AppLocalizations Function()? readL10n;
  final Key? firstNameKey;
  final Key? lastNameKey;
  final AutovalidateMode autovalidateMode;
  final bool autofocusFirstName;
  final ValueChanged<String>? onFirstNameChanged;
  final ValueChanged<String>? onLastNameChanged;

  const PersonNameFieldsRow({
    super.key,
    required this.firstNameController,
    required this.lastNameController,
    required this.l10n,
    this.readL10n,
    this.firstNameKey,
    this.lastNameKey,
    this.autovalidateMode = AutovalidateMode.onUserInteraction,
    this.autofocusFirstName = false,
    this.onFirstNameChanged,
    this.onLastNameChanged,
  });

  @override
  Widget build(BuildContext context) {
    final resolveL10n = readL10n ?? () => l10n;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextFormField(
            key: firstNameKey,
            controller: firstNameController,
            autofocus: autofocusFirstName,
            autovalidateMode: autovalidateMode,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            onChanged: onFirstNameChanged,
            decoration: InputDecoration(
              labelText: l10n.firstName,
              errorMaxLines: 2,
            ),
            validator: (v) => FormValidators.validatePersonName(
              v,
              isFirstName: true,
              l10n: resolveL10n(),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextFormField(
            key: lastNameKey,
            controller: lastNameController,
            autovalidateMode: autovalidateMode,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            onChanged: onLastNameChanged,
            decoration: InputDecoration(
              labelText: l10n.lastName,
              errorMaxLines: 2,
            ),
            validator: (v) => FormValidators.validatePersonName(
              v,
              isFirstName: false,
              l10n: resolveL10n(),
            ),
          ),
        ),
      ],
    );
  }
}

/// Reusable phone input backed by [FormValidators.validatePhone].
class PhoneFormField extends StatelessWidget {
  final TextEditingController controller;
  final AppLocalizations l10n;
  final AppLocalizations Function()? readL10n;
  final Key? fieldKey;
  final String? labelText;
  final String? hintText;
  final bool required;
  final bool skipValidation;
  final bool autofocus;
  final AutovalidateMode autovalidateMode;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;

  const PhoneFormField({
    super.key,
    required this.controller,
    required this.l10n,
    this.readL10n,
    this.fieldKey,
    this.labelText,
    this.hintText,
    this.required = true,
    this.skipValidation = false,
    this.autofocus = false,
    this.autovalidateMode = AutovalidateMode.onUserInteraction,
    this.textInputAction = TextInputAction.next,
    this.onChanged,
    this.onFieldSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final resolveL10n = readL10n ?? () => l10n;
    return TextFormField(
      key: fieldKey,
      controller: controller,
      autofocus: autofocus,
      autovalidateMode: autovalidateMode,
      keyboardType: TextInputType.phone,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      decoration: InputDecoration(
        labelText: labelText ??
            (required ? l10n.phoneRequired : l10n.phoneOptional),
        hintText: hintText ?? l10n.phoneHint,
        prefixIcon: const Icon(Icons.phone_outlined),
        errorMaxLines: 2,
      ),
      validator: skipValidation
          ? (_) => null
          : (v) => FormValidators.validatePhone(
                v,
                required: required,
                l10n: resolveL10n(),
              ),
    );
  }
}

/// Reusable Phone input paired with the "No phone / I will add it later" opt-out
/// checkbox (used in Add Student & Assign Missing-Phone modals).
class PhoneWithSkipSection extends StatelessWidget {
  final TextEditingController controller;
  final bool skipPhone;
  final String phoneFieldLabel;
  final String skipPhoneLabel;
  final AppLocalizations l10n;
  final Key? phoneFieldKey;
  final Key? skipCheckboxKey;
  final bool autofocus;
  final AutovalidateMode autovalidateMode;
  final TextInputAction textInputAction;
  final ValueChanged<String> onPhoneChanged;
  final ValueChanged<bool> onSkipChanged;

  const PhoneWithSkipSection({
    super.key,
    required this.controller,
    required this.skipPhone,
    required this.phoneFieldLabel,
    required this.skipPhoneLabel,
    required this.l10n,
    this.phoneFieldKey,
    this.skipCheckboxKey,
    this.autofocus = false,
    this.autovalidateMode = AutovalidateMode.onUserInteraction,
    this.textInputAction = TextInputAction.next,
    required this.onPhoneChanged,
    required this.onSkipChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PhoneFormField(
          fieldKey: phoneFieldKey,
          controller: controller,
          l10n: l10n,
          labelText: phoneFieldLabel,
          required: !skipPhone,
          skipValidation: skipPhone,
          autofocus: autofocus,
          autovalidateMode:
              skipPhone ? AutovalidateMode.always : autovalidateMode,
          textInputAction: textInputAction,
          onChanged: (v) {
            if (v.trim().isNotEmpty && skipPhone) {
              onSkipChanged(false);
            }
            onPhoneChanged(v);
          },
        ),
        const SizedBox(height: 4),
        CheckboxListTile(
          key: skipCheckboxKey,
          contentPadding: EdgeInsets.zero,
          dense: true,
          controlAffinity: ListTileControlAffinity.leading,
          value: skipPhone,
          onChanged: (v) => onSkipChanged(v ?? false),
          title: Text(
            skipPhoneLabel,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// Reusable student notes / level field with a consistent character limit
/// ([FormValidators.maxStudentNoteLength]) shared across Add Student and Edit
/// Student Details modals.
class StudentNoteFormField extends StatelessWidget {
  final TextEditingController controller;
  final AppLocalizations l10n;
  final Key? fieldKey;
  final int? minLines;
  final int maxLines;
  final TextInputAction textInputAction;

  const StudentNoteFormField({
    super.key,
    required this.controller,
    required this.l10n,
    this.fieldKey,
    this.minLines,
    this.maxLines = 1,
    this.textInputAction = TextInputAction.done,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: fieldKey,
      controller: controller,
      minLines: minLines,
      maxLines: maxLines,
      maxLength: FormValidators.maxStudentNoteLength,
      textInputAction: textInputAction,
      decoration: InputDecoration(
        labelText: l10n.commentLabel,
        alignLabelWithHint: (minLines ?? maxLines) > 1,
        prefixIcon: const Icon(Icons.notes_rounded),
      ),
    );
  }
}
