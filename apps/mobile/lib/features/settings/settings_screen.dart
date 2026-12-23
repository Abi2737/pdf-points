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
import '../../l10n/generated/app_localizations.dart';
import '../camps/camp_creation_sheets.dart';
import '../camps/pending_requests_widgets.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _uploadingAvatar = false;
  bool _biometricBusy = false;

  Future<void> _openEditProfileSheet(AppUser user) async {
    final s = ref.read(stringsProvider);
    final l10n = s.l10n;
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
                        l10n.editProfileTitle,
                        style: Theme.of(sheetCtx)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.editProfilePhoneNote,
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
                                l10n: l10n,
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
                                l10n: l10n,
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
                          labelText: l10n.phoneRequired,
                          hintText: '07xx xxx xxx',
                          prefixIcon: const Icon(Icons.phone_outlined),
                          errorMaxLines: 2,
                        ),
                        validator: (v) => FormValidators.validatePhone(
                          v,
                          isRo: s.isRo,
                          l10n: l10n,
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
                                        content: Text(l10n.profileUpdatedSnack),
                                      ),
                                    );
                                  }
                                } on FormatException catch (e) {
                                  setSheetState(() {
                                    errorMsg = e.message ==
                                            'PHONE_ALREADY_IN_USE'
                                        ? l10n.authErrPhoneInUse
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
    final l10n = ref.read(l10nProvider);
    final ctrl = ref.read(biometricControllerProvider.notifier);
    setState(() => _biometricBusy = true);
    try {
      if (enable) {
        final ok = await ctrl.enableForUser(
          user,
          reason: l10n.biometricEnableReason,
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
                    ? l10n.biometricEnabledSnack
                    : l10n.biometricEnableFailedSnack,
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
              content: Text(l10n.biometricDisabledSnack),
            ),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _biometricBusy = false);
    }
  }

  String _roleBadgeLabel(UserRole role, AppLocalizations l10n) {
    switch (role) {
      case UserRole.admin:
        return l10n.roleAdminBadge;
      case UserRole.campManager:
        return l10n.roleManagerBadge;
      case UserRole.instructor:
        return l10n.roleInstructorBadge;
    }
  }

  Future<void> _pickProfilePhoto() async {
    final l10n = ref.read(l10nProvider);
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
            content: Text(l10n.profilePhotoUpdatedSnack),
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
    final l10n = s.l10n;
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
                              _roleBadgeLabel(user.role, l10n),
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
                      tooltip: l10n.editNameAndPhoneTooltip,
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
                          l10n.biometricSettingTitle,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          biometricEnabled
                              ? l10n.biometricSubActive
                              : (biometric.isSupported
                                  ? l10n.biometricSubSupported
                                  : l10n.biometricSubUnsupported),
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
                              ? l10n.adminSectionTitle
                              : l10n.managerSectionTitle,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: primary,
                          ),
                        ),
                      ),
                      ListTile(
                        key: const Key('admin_import_excel_btn'),
                        leading: Icon(
                          Icons.table_view_rounded,
                          color: primary,
                        ),
                        title: Text(
                          l10n.importExcelTileTitle,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          l10n.importExcelTileSubtitle,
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
                        leading: Icon(
                          Icons.manage_accounts_rounded,
                          color: primary,
                        ),
                        title: Text(
                          user.isAdmin
                              ? l10n.adminUsersTileTitle
                              : l10n.managerUsersTileTitle,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          user.isAdmin
                              ? l10n.adminUsersTileSubtitle
                              : l10n.managerUsersTileSubtitle,
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                        trailing: Icon(Icons.chevron_right_rounded, color: muted),
                        onTap: () => context.push('/settings/users'),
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
                          l10n.lockBiometricTileTitle,
                          style: TextStyle(
                            color: primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          l10n.lockBiometricTileSubtitle,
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
                        biometricEnabled ? l10n.fullSignOut : s.logout,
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
