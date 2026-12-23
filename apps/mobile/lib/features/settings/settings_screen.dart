import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/auth/biometric_controller.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_avatar_image.dart';
import '../../core/validation/form_validators.dart';
import '../../domain/models/camp_models.dart';
import '../camps/camp_creation_sheets.dart';
import '../camps/pending_requests_widgets.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _uploadingAvatar = false;
  bool _adminBusy = false;
  bool _biometricBusy = false;

  Future<void> _openEditProfileSheet(AppUser user) async {
    final s = ref.read(stringsProvider);
    final repo = ref.read(authRepositoryProvider);
    if (repo == null) return;

    final formKey = GlobalKey<FormState>();
    final firstCtrl = TextEditingController(
      text: FormValidators.normalizeName(user.firstName),
    );
    final lastCtrl = TextEditingController(
      text: FormValidators.normalizeName(user.lastName),
    );
    final phoneCtrl = TextEditingController(text: user.phone ?? '');
    var saving = false;
    var submittedOnce = false;
    String? errorMsg;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  18,
                  4,
                  18,
                  MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
                ),
                child: Form(
                  key: formKey,
                  autovalidateMode: AutovalidateMode.disabled,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.isRo
                            ? 'Editează datele de profil'
                            : 'Edit Profile Details',
                        style: Theme.of(sheetCtx)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.isRo
                            ? 'Numărul de telefon poate fi folosit și pentru autentificarea în aplicație.'
                            : 'Your phone number can also be used to sign in to the app.',
                        style: Theme.of(sheetCtx).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              key: const Key('edit_profile_first_name_input'),
                              controller: firstCtrl,
                              autovalidateMode: submittedOnce
                                  ? AutovalidateMode.always
                                  : AutovalidateMode.onUserInteraction,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              onChanged: (_) => setSheetState(() {}),
                              decoration: InputDecoration(
                                labelText: s.firstName,
                                errorMaxLines: 2,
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
                              key: const Key('edit_profile_last_name_input'),
                              controller: lastCtrl,
                              autovalidateMode: submittedOnce
                                  ? AutovalidateMode.always
                                  : AutovalidateMode.onUserInteraction,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              onChanged: (_) => setSheetState(() {}),
                              decoration: InputDecoration(
                                labelText: s.lastName,
                                errorMaxLines: 2,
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
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('edit_profile_phone_input'),
                        controller: phoneCtrl,
                        autovalidateMode: submittedOnce
                            ? AutovalidateMode.always
                            : AutovalidateMode.onUserInteraction,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        onChanged: (_) => setSheetState(() {}),
                        decoration: InputDecoration(
                          labelText: s.isRo
                              ? 'Telefon (obligatoriu)'
                              : 'Phone (required)',
                          hintText: '07xx xxx xxx',
                          prefixIcon: const Icon(Icons.phone_outlined),
                          errorMaxLines: 2,
                        ),
                        validator: (v) => FormValidators.validatePhone(
                          v,
                          isRo: s.isRo,
                          required: true,
                        ),
                      ),
                      if (errorMsg != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          errorMsg!,
                          style: const TextStyle(
                            color: AppTheme.crimson,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        key: const Key('save_edit_profile_btn'),
                        onPressed: saving
                            ? null
                            : () async {
                                setSheetState(() {
                                  submittedOnce = true;
                                  errorMsg = null;
                                });
                                if (!formKey.currentState!.validate()) return;
                                setSheetState(() => saving = true);
                                try {
                                  await repo.updateSelfProfile(
                                    firstName: FormValidators.normalizeName(
                                      firstCtrl.text,
                                    ),
                                    lastName: FormValidators.normalizeName(
                                      lastCtrl.text,
                                    ),
                                    phone: FormValidators.normalizePhone(
                                      phoneCtrl.text,
                                    ),
                                  );
                                  if (sheetCtx.mounted) {
                                    Navigator.of(sheetCtx).pop();
                                  }
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        behavior: SnackBarBehavior.floating,
                                        margin: const EdgeInsets.fromLTRB(
                                          16,
                                          0,
                                          16,
                                          AppTheme.floatingDockClearance + 12,
                                        ),
                                        content: Text(
                                          s.isRo
                                              ? 'Datele de profil au fost actualizate ✓'
                                              : 'Profile updated ✓',
                                        ),
                                      ),
                                    );
                                  }
                                } on FormatException catch (e) {
                                  setSheetState(() {
                                    errorMsg = e.message ==
                                            'PHONE_ALREADY_IN_USE'
                                        ? (s.isRo
                                            ? 'Acest număr de telefon este deja folosit de un alt cont.'
                                            : 'This phone number is already linked to another account.')
                                        : e.message;
                                    saving = false;
                                  });
                                } catch (e) {
                                  setSheetState(() {
                                    errorMsg = '$e';
                                    saving = false;
                                  });
                                }
                              },
                        icon: saving
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppTheme.onAccentPrimary(sheetCtx),
                                ),
                              )
                            : const Icon(Icons.check_rounded),
                        label: Text(s.save),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    firstCtrl.dispose();
    lastCtrl.dispose();
    phoneCtrl.dispose();
  }

  Future<void> _toggleBiometrics(AppUser user, bool enable) async {
    final s = ref.read(stringsProvider);
    final ctrl = ref.read(biometricControllerProvider.notifier);
    setState(() => _biometricBusy = true);
    try {
      if (enable) {
        final ok = await ctrl.enableForUser(
          user,
          reason: s.isRo
              ? 'Confirmă amprenta sau Face ID pentru a activa autentificarea rapidă'
              : 'Verify Fingerprint or Face ID to enable quick biometric unlock',
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(
                16,
                0,
                16,
                AppTheme.floatingDockClearance + 12,
              ),
              content: Text(
                ok
                    ? (s.isRo
                        ? 'Autentificarea cu Amprentă / Face ID a fost activată ✓'
                        : 'Fingerprint / Face ID enabled ✓')
                    : (s.isRo
                        ? 'Activarea a fost anulată sau senzorul biometric nu a răspuns.'
                        : 'Activation cancelled or biometric sensor unavailable.'),
              ),
            ),
          );
        }
      } else {
        await ctrl.disable();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(
                16,
                0,
                16,
                AppTheme.floatingDockClearance + 12,
              ),
              content: Text(
                s.isRo
                    ? 'Autentificarea cu Amprentă / Face ID a fost dezactivată.'
                    : 'Fingerprint / Face ID disabled.',
              ),
            ),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _biometricBusy = false);
    }
  }

  String _roleBadgeLabel(UserRole role, bool isRo) {
    switch (role) {
      case UserRole.admin:
        return 'ADMIN';
      case UserRole.campManager:
        return isRo ? 'RESPONSABIL' : 'MANAGER';
      case UserRole.instructor:
        return 'INSTRUCTOR';
    }
  }

  Future<void> _openManageUsersSheet(AppUser actor) async {
    final s = ref.read(stringsProvider);
    setState(() => _adminBusy = true);
    List<AppUser> users;
    try {
      final fetched = await ref.read(campRepositoryProvider).listAllUsers();
      final camps = ref.read(enrolledCampsProvider).valueOrNull ?? const <Camp>[];
      final managedCampIds = camps
          .where((c) => c.managerIds.contains(actor.uid))
          .map((c) => c.id)
          .toSet();
      users = fetched.where((u) {
        if (u.active) return true;
        if (!u.hasPendingCampRequest) return false;
        if (actor.isAdmin) return true;
        return managedCampIds.contains(u.requestedCampId);
      }).toList();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, content: Text('$e')),
        );
      }
      return;
    } finally {
      if (mounted) setState(() => _adminBusy = false);
    }

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(sheetCtx).size.height * 0.80,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.isRo
                                ? 'Instructori & Aprobări conturi (${users.length})'
                                : 'Instructors & Account Approvals (${users.length})',
                            style: Theme.of(sheetCtx).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          if (!actor.isAdmin) ...[
                            const SizedBox(height: 2),
                            Text(
                              s.isRo
                                  ? 'Ca Responsabil de tabără poți aproba sau șterge cererile pentru taberele tale.'
                                  : 'As Camp Manager you can approve or delete requests for your camps.',
                              style: Theme.of(sheetCtx).textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: users.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, idx) {
                          final u = users[idx];
                          final isSelf = u.uid == actor.uid;
                          final subtitleText = !u.active &&
                                  (u.requestedCampName?.isNotEmpty ?? false)
                              ? '${u.email} · ${u.requestedCampName}'
                              : u.email;
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: u.active
                                  ? AppTheme.sprucePrimary
                                  : AppTheme.amber,
                              foregroundColor: Colors.white,
                              child: Text(
                                u.firstName.isNotEmpty
                                    ? u.firstName[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    u.fullName,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (u.active
                                            ? AppTheme.sprucePrimary
                                            : AppTheme.amber)
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    u.active
                                        ? _roleBadgeLabel(u.role, s.isRo)
                                        : (s.isRo ? 'ÎN AȘTEPTARE' : 'PENDING'),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: u.active
                                          ? AppTheme.sprucePrimary
                                          : AppTheme.amber,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Text(
                              subtitleText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: isSelf
                                ? null
                                : !u.active
                                    ? Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            tooltip: ref.read(l10nProvider).pendingRejectBtn,
                                            icon: const Icon(
                                              Icons.close_rounded,
                                              color: AppTheme.amber,
                                              size: 20,
                                            ),
                                            onPressed: () async {
                                              final l10n = ref.read(l10nProvider);
                                              final campLabel =
                                                  u.requestedCampName ??
                                                      u.requestedJoinCode ??
                                                      '';
                                              final ok =
                                                  await confirmRejectPendingUserDialog(
                                                sheetCtx,
                                                pendingUser: u,
                                                campName: campLabel,
                                                l10n: l10n,
                                              );
                                              if (!ok) return;
                                              await ref
                                                  .read(campRepositoryProvider)
                                                  .rejectPendingUser(
                                                    uid: u.uid,
                                                    campName: campLabel,
                                                  );
                                              setSheetState(() {
                                                users.removeAt(idx);
                                              });
                                            },
                                          ),
                                          if (actor.isAdmin)
                                            IconButton(
                                              tooltip: ref
                                                  .read(l10nProvider)
                                                  .blockPendingConfirm,
                                              icon: const Icon(
                                                Icons.block_rounded,
                                                color: AppTheme.crimson,
                                                size: 19,
                                              ),
                                              onPressed: () async {
                                                final l10n =
                                                    ref.read(l10nProvider);
                                                final ok =
                                                    await confirmBlockPendingUserDialog(
                                                  sheetCtx,
                                                  pendingUser: u,
                                                  l10n: l10n,
                                                );
                                                if (!ok) return;
                                                await ref
                                                    .read(campRepositoryProvider)
                                                    .blockPendingUser(
                                                      uid: u.uid,
                                                      phone: u.phone,
                                                    );
                                                setSheetState(() {
                                                  users.removeAt(idx);
                                                });
                                              },
                                            ),
                                          FilledButton(
                                            style: FilledButton.styleFrom(
                                              minimumSize: const Size(0, 36),
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 12,
                                              ),
                                            ),
                                            onPressed: () async {
                                              await ref
                                                  .read(campRepositoryProvider)
                                                  .approvePendingUser(
                                                    pendingUser: u,
                                                    actor: actor,
                                                  );
                                              setSheetState(() {
                                                users[idx] = u.copyWith(
                                                  active: true,
                                                  blocked: false,
                                                  requestedCampId: null,
                                                  requestedCampName: null,
                                                  requestedJoinCode: null,
                                                  requestedAt: null,
                                                  rejectedCampName: null,
                                                  rejectedAt: null,
                                                );
                                              });
                                            },
                                            child: Text(s.isRo ? 'Aprobă' : 'Approve'),
                                          ),
                                        ],
                                      )
                                    : actor.isAdmin
                                        ? PopupMenuButton<String>(
                                            icon: const Icon(Icons.more_vert_rounded),
                                            onSelected: (action) async {
                                              final repo =
                                                  ref.read(campRepositoryProvider);
                                              if (action == 'role_admin' ||
                                                  action == 'role_manager' ||
                                                  action == 'role_instructor') {
                                                final nextRole = switch (action) {
                                                  'role_admin' => UserRole.admin,
                                                  'role_manager' =>
                                                    UserRole.campManager,
                                                  _ => UserRole.instructor,
                                                };
                                                await repo.setUserRole(
                                                  uid: u.uid,
                                                  role: nextRole,
                                                );
                                                setSheetState(() {
                                                  users[idx] =
                                                      u.copyWith(role: nextRole);
                                                });
                                                return;
                                              }
                                              if (action == 'deactivate') {
                                                final ok = await showDialog<bool>(
                                                  context: sheetCtx,
                                                  builder: (cCtx) => AlertDialog(
                                                    title: Text(
                                                      s.isRo
                                                          ? 'Dezactivezi contul?'
                                                          : 'Deactivate account?',
                                                    ),
                                                    content: Text(
                                                      s.isRo
                                                          ? '${u.fullName} nu va mai putea accesa taberele până la reactivare.'
                                                          : '${u.fullName} will lose access to camps until reactivated.',
                                                    ),
                                                    actions: [
                                                      TextButton(
                                                        onPressed: () =>
                                                            Navigator.of(cCtx)
                                                                .pop(false),
                                                        child: Text(s.cancel),
                                                      ),
                                                      FilledButton(
                                                        style: FilledButton.styleFrom(
                                                          backgroundColor:
                                                              AppTheme.crimson,
                                                        ),
                                                        onPressed: () =>
                                                            Navigator.of(cCtx)
                                                                .pop(true),
                                                        child: Text(
                                                          s.isRo
                                                              ? 'Dezactivează'
                                                              : 'Deactivate',
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                                if (ok != true) return;
                                                await repo.setUserActiveStatus(
                                                  uid: u.uid,
                                                  active: false,
                                                );
                                                setSheetState(() {
                                                  users[idx] =
                                                      u.copyWith(active: false);
                                                });
                                              }
                                            },
                                            itemBuilder: (_) => [
                                              PopupMenuItem(
                                                value: 'role_instructor',
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      u.role == UserRole.instructor
                                                          ? Icons.check_rounded
                                                          : Icons.person_outline,
                                                      size: 18,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Text(s.isRo
                                                        ? 'Rol: Instructor'
                                                        : 'Role: Instructor'),
                                                  ],
                                                ),
                                              ),
                                              PopupMenuItem(
                                                value: 'role_manager',
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      u.role == UserRole.campManager
                                                          ? Icons.check_rounded
                                                          : Icons
                                                              .admin_panel_settings_outlined,
                                                      size: 18,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Text(s.isRo
                                                        ? 'Rol: Responsabil de tabără'
                                                        : 'Role: Camp Manager'),
                                                  ],
                                                ),
                                              ),
                                              PopupMenuItem(
                                                value: 'role_admin',
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      u.role == UserRole.admin
                                                          ? Icons.check_rounded
                                                          : Icons.security_rounded,
                                                      size: 18,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Text(s.isRo
                                                        ? 'Rol: Admin'
                                                        : 'Role: Admin'),
                                                  ],
                                                ),
                                              ),
                                              const PopupMenuDivider(),
                                              PopupMenuItem(
                                                value: 'deactivate',
                                                child: Row(
                                                  children: [
                                                    const Icon(
                                                      Icons.block_rounded,
                                                      size: 18,
                                                      color: AppTheme.crimson,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Text(
                                                      s.isRo
                                                          ? 'Dezactivează contul'
                                                          : 'Deactivate account',
                                                      style: const TextStyle(
                                                        color: AppTheme.crimson,
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          )
                                        : null,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _pickProfilePhoto() async {
    final s = ref.read(stringsProvider);
    final repo = ref.read(authRepositoryProvider);
    if (repo == null) return;

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 78,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setState(() => _uploadingAvatar = true);
      await repo.updateProfilePhoto(bytes: bytes);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              s.isRo ? 'Poza de profil a fost actualizată ✓' : 'Profile photo updated ✓',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('$e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final lang = ref.watch(appLangProvider);
    final themeMode = ref.watch(themeModeProvider);
    final user = ref.watch(currentUserProvider).valueOrNull;
    final bundle = ref.watch(activeCampBundleProvider).valueOrNull;
    final pendingRequests =
        ref.watch(visiblePendingRequestsProvider).valueOrNull ?? const <AppUser>[];
    final biometric = ref.watch(biometricControllerProvider);
    final biometricEnabled = biometric.isEnabledFor(user?.uid);

    final theme = Theme.of(context);
    final primary = AppTheme.accentPrimary(context);
    final onPrimary = AppTheme.onAccentPrimary(context);
    final muted = AppTheme.mutedText(context);
    final border = AppTheme.subtleBorder(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            14,
            10,
            14,
            AppTheme.floatingDockClearance + 24,
          ),
          children: [
            // Clean Inline Header (No fixed AppBar!)
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 0, 2, 12),
              child: Text(
                s.tabSettings,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
            ),

            if (user != null)
              Container(
                decoration: AppTheme.cardDecoration(context),
                clipBehavior: Clip.antiAlias,
                child: Material(
                  type: MaterialType.transparency,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    leading: GestureDetector(
                      onTap: _uploadingAvatar ? null : _pickProfilePhoto,
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: AppPhotoView(
                              photoUrl: user.photoUrl,
                              width: 50,
                              height: 50,
                              fallback: Container(
                                width: 50,
                                height: 50,
                                decoration: const BoxDecoration(
                                  gradient: AppTheme.headerGradient,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  user.firstName.isNotEmpty
                                      ? user.firstName[0].toUpperCase()
                                      : 'I',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            right: -1,
                            bottom: -1,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: primary,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: _uploadingAvatar
                                  ? SizedBox(
                                      width: 11,
                                      height: 11,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: onPrimary,
                                      ),
                                    )
                                  : Icon(
                                      Icons.camera_alt_rounded,
                                      size: 11,
                                      color: onPrimary,
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    title: Row(
                      children: [
                        Flexible(
                          child: Text(
                            user.fullName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (user.isAdmin || user.isCampManager) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: 0.13),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _roleBadgeLabel(user.role, s.isRo),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.email,
                          style: TextStyle(fontSize: 12.5, color: muted),
                        ),
                        if (user.phone != null && user.phone!.trim().isNotEmpty)
                          Text(
                            user.phone!,
                            style: TextStyle(fontSize: 12, color: muted),
                          ),
                        const SizedBox(height: 2),
                        Text(
                          s.changeProfilePhoto,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                      ],
                    ),
                    trailing: IconButton(
                      key: const Key('edit_profile_btn'),
                      tooltip: s.isRo
                          ? 'Editează nume & telefon'
                          : 'Edit name & phone',
                      icon: Icon(Icons.edit_outlined, color: primary, size: 20),
                      onPressed: () => _openEditProfileSheet(user),
                    ),
                    onTap: _uploadingAvatar ? null : _pickProfilePhoto,
                  ),
                ),
              ),
            const SizedBox(height: 12),

            if (user != null && pendingRequests.isNotEmpty) ...[
              PendingRequestsCard(
                key: const Key('settings_pending_requests_card'),
                requests: pendingRequests,
                actor: user,
                onOpenCamp: (campId) => context.push('/camps/$campId'),
              ),
              const SizedBox(height: 12),
            ],

            Container(
              decoration: AppTheme.cardDecoration(context),
              clipBehavior: Clip.antiAlias,
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.language_rounded, color: primary),
                      title: Text(
                        s.language,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      trailing: SegmentedButton<AppLang>(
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
                    Divider(height: 1, color: border),
                    SwitchListTile(
                      secondary: Icon(Icons.dark_mode_outlined, color: primary),
                      title: Text(
                        s.darkMode,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        s.darkModeSub,
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                      value: themeMode == ThemeMode.dark,
                      onChanged: (val) {
                        ref.read(themeModeProvider.notifier).setDark(val);
                      },
                    ),
                    if (user != null) ...[
                      Divider(height: 1, color: border),
                      SwitchListTile(
                        key: const Key('biometric_settings_switch'),
                        secondary:
                            Icon(Icons.fingerprint_rounded, color: primary),
                        title: Text(
                          s.isRo
                              ? 'Amprentă / Face ID'
                              : 'Fingerprint / Face ID',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          biometricEnabled
                              ? (s.isRo
                                  ? 'Activ · Deblocare rapidă la deschidere sau blocare manuală'
                                  : 'Active · Quick unlock on launch or manual lock')
                              : (biometric.isSupported
                                  ? (s.isRo
                                      ? 'Deblochează aplicația rapid cu amprenta sau Face ID (inclusiv offline)'
                                      : 'Unlock the app quickly with Fingerprint or Face ID (works offline)')
                                  : (s.isRo
                                      ? 'Indisponibil pe acest dispozitiv sau browser'
                                      : 'Unavailable on this device or browser')),
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                        value: biometricEnabled,
                        onChanged: (_biometricBusy ||
                                (!biometricEnabled && !biometric.isSupported))
                            ? null
                            : (val) => _toggleBiometrics(user, val),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            if (user != null && user.canApproveInstructors) ...[
              const SizedBox(height: 12),
              Container(
                decoration: AppTheme.cardDecoration(context),
                clipBehavior: Clip.antiAlias,
                child: Material(
                  type: MaterialType.transparency,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Text(
                          user.isAdmin
                              ? (s.isRo
                                  ? 'Administrare Firebase (v2)'
                                  : 'Firebase Admin (v2)')
                              : (s.isRo
                                  ? 'Responsabil de tabără (v2)'
                                  : 'Camp Manager (v2)'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: primary,
                          ),
                        ),
                      ),
                      ListTile(
                        key: const Key('admin_import_excel_btn'),
                        enabled: !_adminBusy,
                        leading: Icon(
                          Icons.table_view_rounded,
                          color: primary,
                        ),
                        title: Text(
                          s.isRo
                              ? 'Importă tabere din Excel (.xlsx)'
                              : 'Import camps from Excel (.xlsx)',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          s.isRo
                              ? 'Încarcă unul sau mai multe fișiere .xlsx pe 2027 direct în Firestore'
                              : 'Upload one or more .xlsx files for 2027 directly to Firestore',
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                        trailing: Icon(Icons.chevron_right_rounded, color: muted),
                        onTap: () => showImportExcelCampsDialog(
                          context,
                          ref,
                          creator: user,
                        ),
                      ),
                      Divider(height: 1, color: border),
                      ListTile(
                        key: const Key('admin_manage_users_btn'),
                        enabled: !_adminBusy,
                        leading: Icon(
                          Icons.manage_accounts_rounded,
                          color: primary,
                        ),
                        title: Text(
                          user.isAdmin
                              ? (s.isRo
                                  ? 'Instructori, Roluri & Aprobări'
                                  : 'Instructors, Roles & Approvals')
                              : (s.isRo
                                  ? 'Aprobări instructori noi'
                                  : 'Approve New Instructors'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          user.isAdmin
                              ? (s.isRo
                                  ? 'Aprobă conturi, setează Responsabili de tabără sau dezactivează'
                                  : 'Approve accounts, assign Camp Managers, or revoke access')
                              : (s.isRo
                                  ? 'Aprobă conturile noi în așteptare'
                                  : 'Approve pending instructor accounts'),
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                        trailing: _adminBusy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(Icons.chevron_right_rounded, color: muted),
                        onTap: () => _openManageUsersSheet(user),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),

            Container(
              decoration: AppTheme.cardDecoration(context),
              clipBehavior: Clip.antiAlias,
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                    if (bundle != null) ...[
                      ListTile(
                        leading: Icon(Icons.terrain_outlined, color: primary),
                        title: Text(
                          s.changeCamp,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          bundle.camp.name,
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                        trailing: Icon(Icons.chevron_right_rounded, color: muted),
                        onTap: () => context.go('/camps'),
                      ),
                      Divider(height: 1, color: border),
                    ],
                    if (user != null && biometricEnabled) ...[
                      ListTile(
                        key: const Key('lock_now_biometric_btn'),
                        leading: Icon(Icons.lock_outline_rounded, color: primary),
                        title: Text(
                          s.isRo
                              ? 'Blochează (Amprentă / Face ID)'
                              : 'Lock (Fingerprint / Face ID)',
                          style: TextStyle(
                            color: primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          s.isRo
                              ? 'Păstrează accesul rapid de pe ecranul de Login'
                              : 'Keeps 1-tap biometric unlock on Login screen',
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                        onTap: () => ref
                            .read(biometricControllerProvider.notifier)
                            .lockNow(user),
                      ),
                      Divider(height: 1, color: border),
                    ],
                    ListTile(
                      leading: const Icon(
                        Icons.logout_rounded,
                        color: AppTheme.crimson,
                      ),
                      title: Text(
                        biometricEnabled
                            ? (s.isRo
                                ? 'Deconectare completă'
                                : 'Full Sign Out')
                            : s.logout,
                        style: const TextStyle(
                          color: AppTheme.crimson,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      onTap: () => signOutAll(ref),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
