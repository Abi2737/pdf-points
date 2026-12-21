import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Gate screen shown to newly registered accounts (`active == false`) until they either
/// redeem a valid non-expired `campInvites/{code}` OR are manually approved by an Admin.
class PendingActivationScreen extends ConsumerStatefulWidget {
  const PendingActivationScreen({super.key});

  @override
  ConsumerState<PendingActivationScreen> createState() =>
      _PendingActivationScreenState();
}

class _PendingActivationScreenState
    extends ConsumerState<PendingActivationScreen> {
  final _codeCtrl = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _activateWithCode() async {
    final s = ref.read(stringsProvider);
    final user = ref.read(currentUserProvider).valueOrNull;
    final code = _codeCtrl.text.trim();
    if (user == null || code.isEmpty) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final camp = await ref
          .read(campRepositoryProvider)
          .joinCampByCode(joinCode: code, user: user);
      if (camp != null && mounted) {
        ref.read(activeCampIdProvider.notifier).state = camp.id;
        ref.read(selectedSkiDayProvider.notifier).state =
            camp.skiDays.isNotEmpty ? camp.skiDays.first : null;
      }
    } on FormatException catch (e) {
      if (mounted) {
        setState(() {
          if (e.message == 'EXPIRED_CODE') {
            _error = s.isRo
                ? 'Acest cod de tabără a expirat. Cere un cod activ sau aprobare manuală de la administrator.'
                : 'This camp code has expired. Ask the organizer for an active code or manual approval.';
          } else {
            _error = s.isRo
                ? 'Cod de tabără invalid. Verifică literele/cifrele primite pe WhatsApp.'
                : 'Invalid camp code. Please check the code received from the organizer.';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = s.isRo
              ? 'Nu am putut activa contul. Verifică codul sau conexiunea la internet.'
              : 'Could not activate account. Please check your code or internet connection.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final lang = ref.watch(appLangProvider);
    final user = ref.watch(currentUserProvider).valueOrNull;
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
                  const SizedBox(height: 16),
                  Center(
                    child: Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: AppTheme.sprucePrimary.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.verified_user_outlined,
                        color: AppTheme.sprucePrimary,
                        size: 34,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    s.isRo
                        ? 'Activare cont instructor'
                        : 'Instructor Account Activation',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    s.isRo
                        ? 'Salut, ${user?.firstName ?? ''}! Pentru securitatea datelor participanților, conturile noi trebuie activate cu un cod activ de tabără sau aprobate de un administrator.'
                        : 'Hi ${user?.firstName ?? ''}! To protect participant data, new accounts require an active camp code or manual approval from an admin.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            key: const Key('camp_invite_code_input'),
                            controller: _codeCtrl,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _activateWithCode(),
                            decoration: InputDecoration(
                              labelText: s.isRo
                                  ? 'Cod de tabără (ex. adulti-3-2027)'
                                  : 'Camp invite code (e.g. adulti-3-2027)',
                              prefixIcon: const Icon(Icons.key_rounded),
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
                          FilledButton.icon(
                            key: const Key('activate_with_code_btn'),
                            onPressed: _busy ? null : _activateWithCode,
                            icon: _busy
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.lock_open_rounded),
                            label: Text(
                              s.isRo
                                  ? 'Activează contul & Intră în tabără'
                                  : 'Activate & Join Camp',
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            s.isRo
                                ? 'Nu ai codul încă? Un administrator te poate aproba manual din Setări → Instructori, iar aplicația se va debloca automat.'
                                : 'No code yet? An admin can approve your account manually from Settings → Instructors, and this screen will unlock automatically.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextButton.icon(
                    onPressed: _busy ? null : () => signOutAll(ref),
                    icon: const Icon(Icons.logout_rounded, color: AppTheme.crimson),
                    label: Text(
                      s.logout,
                      style: const TextStyle(
                        color: AppTheme.crimson,
                        fontWeight: FontWeight.w600,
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
