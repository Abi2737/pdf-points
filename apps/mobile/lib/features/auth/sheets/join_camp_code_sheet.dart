import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_modal.dart';
import '../../../core/validation/form_validators.dart';

Future<void> showJoinCampCodeDialog(BuildContext context, WidgetRef ref) async {
  final l10n = ref.read(l10nProvider);
  final user = ref.read(currentUserProvider).valueOrNull;
  if (user == null) return;

  final formKey = GlobalKey<FormState>();
  final ctrl = TextEditingController();
  String? error;
  bool busy = false;
  bool obscureCode = true;
  bool submittedOnce = false;

  await showDialog<void>(
    context: context,
    builder: (ctx) {
      return ModalDisposeScope(
        onDispose: ctrl.dispose,
        child: StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text(l10n.joinWithCode),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  autovalidateMode: AutovalidateMode.disabled,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        key: const Key('join_camp_code_input'),
                        controller: ctrl,
                        autofocus: true,
                        obscureText: obscureCode,
                        enableSuggestions: false,
                        autocorrect: false,
                        autovalidateMode: submittedOnce
                            ? AutovalidateMode.always
                            : AutovalidateMode.onUserInteraction,
                        onChanged: (_) {
                          if (error != null) {
                            setDialogState(() => error = null);
                          }
                        },
                        validator: (v) => FormValidators.validateCampInviteCode(
                          v,
                          l10n: l10n,
                        ),
                        decoration: InputDecoration(
                          hintText: l10n.campCodeHint,
                          prefixIcon: const Icon(Icons.key_rounded),
                          errorMaxLines: 2,
                          suffixIcon: IconButton(
                            key: const Key('toggle_join_camp_code_visibility'),
                            tooltip: obscureCode
                                ? l10n.showCodeTooltip
                                : l10n.hideCodeTooltip,
                            icon: Icon(
                              obscureCode
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 20,
                            ),
                            onPressed: () {
                              setDialogState(() => obscureCode = !obscureCode);
                            },
                          ),
                        ),
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          error!,
                          style: const TextStyle(
                            color: AppTheme.crimson,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.of(ctx).pop(),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                key: const Key('confirm_join_camp_code_btn'),
                onPressed: busy
                    ? null
                    : () async {
                        setDialogState(() {
                          submittedOnce = true;
                          error = null;
                        });
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() => busy = true);
                        try {
                          final camp = await ref
                              .read(campRepositoryProvider)
                              .joinCampByCode(
                                joinCode: FormValidators
                                    .normalizeCampInviteCode(ctrl.text),
                                user: user,
                              );
                          if (camp == null) {
                            setDialogState(() {
                              error = l10n.invalidCampCode;
                              busy = false;
                            });
                            return;
                          }
                          if (ctx.mounted) Navigator.of(ctx).pop();
                          await selectActiveCamp(ref, camp);
                          if (context.mounted) {
                            context.go('/group');
                          }
                        } on FormatException catch (e) {
                          setDialogState(() {
                            error = e.message == 'EXPIRED_CODE'
                                ? l10n.campCodeExpiredShort
                                : l10n.invalidCampCode;
                            busy = false;
                          });
                        } catch (_) {
                          setDialogState(() {
                            error = l10n.invalidCampCode;
                            busy = false;
                          });
                        }
                      },
                child: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(l10n.join),
              ),
            ],
          );
        },
        ),
      );
    },
  );
}
